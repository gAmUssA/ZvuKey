# frozen_string_literal: true

require "fileutils"
require "json"
require "open3"
require "tmpdir"

# Run every command from ios/, even when Fastlane switches to fastlane/.
class ZvuKey
  class Error < StandardError; end

  ID = "io.gamov.zvukey"
  PROFILE = ".jex-personal/project.json"
  COMPACT_NOTICE = "CompactUltra-v1.txt"
  PROJECT = %w[-project HEXMobile.xcodeproj -scheme HEXMobile
               -onlyUsePackageVersionsFromResolvedFile -disableAutomaticPackageResolution].freeze
  DEV_TEST = "HEXMobileTests/DictationControllerTests/testGigaAMDevOnlyKeyboardHandoff"
  EXTENSIONS = {
    "com.apple.keyboard-service" => "#{ID}.keyboard",
    "com.apple.widgetkit-extension" => "#{ID}.widgets"
  }.freeze
  PRIVATE_INPUTS = %w[HEXMobile/Feedback.local.xcconfig HEXShared/JexDictationRelay.plist NeuralLM/jex-lm.bin].freeze

  def initialize(root = File.expand_path("..", __dir__))
    @root = File.realpath(root)
    @output = File.join(@root, "build/testflight")
  end

  def test!(dev_only: false)
    device = ENV["SIM_UDID"].to_s
    unless device.match?(/\A[0-9a-f]{8}(?:-[0-9a-f]{4}){3}-[0-9a-f]{12}\z/i)
      raise Error, "Set SIM_UDID to an iPhone simulator UUID from xcrun simctl list devices available."
    end
    prepare!
    FileUtils.mkdir_p(@output)
    results = Dir.mktmpdir(dev_only ? "gigaam-dev-" : "tests-", @output)
    bundle = File.join(results, "Tests.xcresult")
    args = ["test", *PROJECT, "-destination", "platform=iOS Simulator,id=#{device}",
            "-derivedDataPath", "build/DD", "-parallel-testing-enabled", "NO", "-resultBundlePath", bundle]
    env = { "SWIFT_DETERMINISTIC_HASHING" => "1", "TEST_RUNNER_SWIFT_DETERMINISTIC_HASHING" => "1" }
    env["TEST_RUNNER_ZVUKEY_EXPECT_COMPACT"] = compact_ultra? ? "1" : "0"
    if dev_only
      Dir.mktmpdir("zvukey-speech-") do |dir|
        clip = File.join(dir, "mixed")
        run!("say", "-v", "Milena", "-r", "155", "-o", "#{clip}.aiff",
             "Открой GitHub и запусти Docker. Потом проверь логи на сервере.")
        run!("afconvert", "-f", "WAVE", "-d", "LEI16@16000", "-c", "1", "#{clip}.aiff", "#{clip}.wav")
        env["TEST_RUNNER_ZVUKEY_GIGAAM_DEV_CLIP"] = "#{clip}.wav"
        xcode!(*args, "-only-testing:#{DEV_TEST}", env: env, log: File.join(results, "test.log"))
      end
    else
      xcode!(*args, env: env, log: File.join(results, "test.log"))
    end
    summary = JSON.parse(read!("xcrun", "xcresulttool", "get", "test-results", "summary", "--path", bundle))
    passed = summary.fetch("passedTests")
    skipped = summary.fetch("skippedTests")
    puts "#{passed} passed, #{skipped} skipped. Results in #{bundle}"
    unless summary["result"] == "Passed" && summary["failedTests"] == 0 && passed.positive? &&
           (!dev_only || (passed == 1 && skipped.zero?))
      raise Error, "Expected passing tests. The Dev-only check must run exactly once without skips."
    end
  end

  def archive!(options, signed:)
    name = release_name(options)
    team = release_team!(signed)
    PRIVATE_INPUTS.each do |path|
      raise Error, "Move #{path} outside the checkout before archiving." if File.exist?(File.join(@root, path))
    end
    folder = File.join(@output, signed ? "signed" : "unsigned")
    archive = File.join(folder, "#{name}.xcarchive")
    ipa = File.join(folder, "#{name}.ipa")
    raise Error, "Move the previous #{name} artifacts aside first." if File.exist?(archive) || File.exist?(ipa)

    prepare!
    FileUtils.mkdir_p(folder)
    args = ["archive", *PROJECT, "-configuration", "Release", "-destination", "generic/platform=iOS",
            "-derivedDataPath", "build/ArchiveDD", "-archivePath", archive,
            "MARKETING_VERSION=#{options[:version]}", "CURRENT_PROJECT_VERSION=#{options[:build]}"]
    args << "CODE_SIGNING_ALLOWED=NO" unless signed
    xcode!(*args, log: File.join(folder, "#{name}.log"))
    check_app!(File.join(archive, "Products/Applications"), options, unsigned: !signed)
    puts "Checked #{archive}"
    return archive unless signed

    Dir.mktmpdir("export-", folder) do |dir|
      xcode!("-exportArchive", "-archivePath", archive, "-exportOptionsPlist", "fastlane/ExportOptions.plist",
             "-exportPath", dir, log: File.join(folder, "#{name}-export.log"))
      products = Dir.glob(File.join(dir, "*.ipa"))
      raise Error, "Expected exactly one exported IPA." unless products.one?

      check_ipa!(products.first, options, team)
      File.rename(products.first, ipa)
    end
    puts "Checked #{ipa}"
    ipa
  end

  def upload_options!(options)
    ipa = File.join(@output, "signed", "#{release_name(options)}.ipa")
    raise Error, "Run build_beta for this version and build first." unless File.file?(ipa)

    team = release_team!(true)
    key = ENV["ZVUKEY_ASC_KEY_JSON"].to_s
    unless key.start_with?("/") && File.file?(key) && !File.realpath(key).start_with?(File.dirname(@root) + "/")
      raise Error, "Set ZVUKEY_ASC_KEY_JSON to a Fastlane API key JSON file outside the repository."
    end
    check_ipa!(ipa, options, team)
    { ipa: ipa, api_key_path: key, app_identifier: ID, skip_submission: true, distribute_only: false,
      skip_waiting_for_build_processing: true, distribute_external: false,
      submit_beta_review: false, notify_external_testers: false }
  end

  private

  def release_name(options)
    unless options[:version].to_s.match?(/\A(?:0|[1-9][0-9]*)(?:\.(?:0|[1-9][0-9]*)){2}\z/) &&
           options[:build].to_s.match?(/\A[1-9][0-9]*\z/)
      raise Error, "Supply a three-part version and a positive integer build, e.g. version:1.0.0 build:1."
    end
    "ZvuKey-#{options[:version]}-#{options[:build]}"
  end

  def release_team!(signed)
    path = File.join(@root, PROFILE)
    return unless signed || File.file?(path)

    profile = File.file?(path) ? JSON.parse(File.read(path)) : {}
    unless profile.is_a?(Hash) && profile["bundle_id"] == ID && profile["shared"] == true &&
           profile["team"].is_a?(String) && profile["team"].match?(/\A[A-Z0-9]{10}\z/)
      raise Error, "Use a shared #{ID} personal project for signing, or a clean checkout for unsigned builds."
    end
    profile["team"]
  rescue JSON::ParserError
    raise Error, "Regenerate the invalid local project settings with scripts/personal-project.py."
  end

  def compact_ultra?
    case ENV.fetch("ZVUKEY_COMPACT_ULTRA", "0")
    when "0" then false
    when "1" then true
    else raise Error, "Use 1 or 0 for ZVUKEY_COMPACT_ULTRA."
    end
  end

  def prepare!
    python = %w[uv run --no-project --no-python-downloads --python >=3.12 python -B]
    if File.file?(File.join(@root, PROFILE))
      run!(*python, "scripts/personal-project.py", *(compact_ultra? ? ["--compact-ultra"] : []))
    elsif compact_ultra?
      raise Error, "Compact Ultra needs the shared personal project and staged FluidAudio."
    else
      run!("xcodegen", "generate")
    end
    run!(*python, "scripts/check-jex-name.py", "source", ".")
    run!("scripts/audit-ios-privacy.sh", "--source-only")
  end

  def check_ipa!(ipa, options, team)
    Dir.mktmpdir("zvukey-ipa-") do |dir|
      run!("ditto", "-x", "-k", ipa, dir)
      check_app!(File.join(dir, "Payload"), options, team: team)
    end
  end

  def check_app!(directory, options, unsigned: false, team: nil)
    apps = Dir.glob(File.join(directory, "*.app"))
    raise Error, "Expected exactly one iOS app." unless apps.one?

    app = apps.first
    plugins = Dir.glob(File.join(app, "PlugIns", "*"))
    unless plugins.size == EXTENSIONS.size && plugins.all? { |path| path.end_with?(".appex") }
      raise Error, "Expected keyboard and widget extensions."
    end

    run!("codesign", "--verify", "--deep", "--strict", app) if team
    ids = [app, *plugins].map do |path|
      id = check_info!(path, options, app: path == app)
      notice = File.join(path, COMPACT_NOTICE)
      if compact_ultra? && id != "#{ID}.widgets"
        source = File.join(@root, "benchmark", "compact-ultra", COMPACT_NOTICE)
        unless File.file?(notice) && File.file?(source) && FileUtils.compare_file(source, notice)
          raise Error, "Missing or stale Compact Ultra support in #{File.basename(path)}."
        end
      elsif File.exist?(notice)
        raise Error, "Unexpected Compact Ultra support in #{File.basename(path)}."
      end
      if unsigned && %w[_CodeSignature embedded.mobileprovision].any? { |item| File.exist?(File.join(path, item)) }
        raise Error, "Found signing data in the unsigned archive."
      end
      check_entitlements!(path, id, team) if team
      id
    end
    raise Error, "Duplicate extension." unless ids.uniq == ids
    forbidden = "{*.gguf,jex-lm.bin,JexDictationRelay.plist,Folded.mlmodelc,*.mlpackage,CompactUltra-Encoder.zip}"
    if Dir.glob(File.join(app, "**", forbidden), File::FNM_CASEFOLD).any?
      raise Error, "Remove private configuration or model weights from the app."
    end
    run!("python3", "-B", "scripts/check-jex-name.py", "bundle", app)
    run!("scripts/audit-ios-privacy.sh", app, env: { "HEX_BUNDLE_ID_PREFIX" => ID })
  end

  def check_info!(path, options, app:)
    info = plist!(File.join(path, "Info.plist"))
    extension = info["NSExtension"]
    unless app || extension.is_a?(Hash)
      raise Error, "Invalid NSExtension in #{File.basename(path)}."
    end
    id = app ? ID : EXTENSIONS[extension["NSExtensionPointIdentifier"]]
    raise Error, "Wrong public bundle identifier." unless id && info["CFBundleIdentifier"] == id
    unless info["DTPlatformName"] == "iphoneos" && info["CFBundleVersion"] == options[:build].to_s &&
           info["CFBundleShortVersionString"] == options[:version].to_s
      raise Error, "Wrong platform, version or build in #{File.basename(path)}."
    end
    if app
      schemes = info.fetch("CFBundleURLTypes", []).flat_map { |item| item["CFBundleURLSchemes"] }
      raise Error, "Unexpected keyboard URL scheme." unless schemes == ["#{ID}.dictation"]
      raise Error, "Remove the private feedback key." unless info["BellhopReportKey"].to_s.empty?
    elsif id == "#{ID}.keyboard"
      check_keyboard!(info, extension)
    end
    if id != "#{ID}.widgets" && info["JexBundlePrefix"] != ID
      raise Error, "Incorrect shared keyboard prefix."
    end
    id
  end

  def check_keyboard!(info, extension)
    raise Error, "Invalid keyboard CFBundlePackageType." unless info["CFBundlePackageType"] == "XPC!"
    unless extension["NSExtensionPrincipalClass"] == "HEXKeyboard.KeyboardViewController"
      raise Error, "Invalid keyboard NSExtensionPrincipalClass. Check the compiled module and controller names."
    end

    attributes = extension["NSExtensionAttributes"]
    raise Error, "Missing keyboard NSExtensionAttributes." unless attributes.is_a?(Hash)

    { "IsASCIICapable" => true, "PrimaryLanguage" => "mul", "RequestsOpenAccess" => true }.each do |key, value|
      raise Error, "Invalid keyboard #{key}. Expected #{value.inspect}." unless attributes[key] == value
    end
  end

  def check_entitlements!(path, id, team)
    xml = read!("codesign", "-d", "--entitlements", "-", "--xml", path)
    entitlements = plist!("-", input: xml)
    unless entitlements["com.apple.developer.team-identifier"] == team &&
           entitlements["application-identifier"].to_s.split(".", 2).last == id &&
           !entitlements["get-task-allow"] && (id != ID || entitlements["beta-reports-active"] == true)
      raise Error, "Invalid distribution entitlements in #{File.basename(path)}."
    end
    return if id == "#{ID}.widgets"
    return if entitlements["com.apple.security.application-groups"] == ["group.#{ID}"]

    raise Error, "The app and keyboard must share group.#{ID}."
  end

  def plist!(path, input: "")
    JSON.parse(read!("plutil", "-convert", "json", "-o", "-", path, input: input))
  end

  def read!(*command, input: "")
    output, _, status = Open3.capture3(*command, stdin_data: input, chdir: @root)
    raise Error, "Could not read output from #{command.first}." unless status.success?

    output
  end

  def run!(*command, env: {})
    return if system(env, *command, chdir: @root)

    raise Error, "#{command.first} failed. See the output above."
  end

  def xcode!(*args, log:, env: {})
    puts "Running xcodebuild #{args.first}. Log in #{log}"
    return if system(env, "xcodebuild", *args, chdir: @root, out: log, err: [:child, :out])

    raise Error, "xcodebuild #{args.first} failed. See #{log}."
  end
end
