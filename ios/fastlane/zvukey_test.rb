# frozen_string_literal: true

require "minitest/autorun"
require_relative "zvukey"

# Exercise the same delivery methods as the Fastfile. Only replace the Mac
# processes at the boundary. No Apple account, signing identity or audio I/O.
class ZvuKeyTest < Minitest::Test
  ID = "io.gamov.zvukey"
  TEAM = "TEST" + "0" * 6
  RELEASE = { version: "1.2.3", build: "42" }.freeze

  class Fixture < ZvuKey
    attr_reader :commands
    attr_accessor :summary, :entitlements, :artifacts

    def initialize(root)
      super
      @commands = []
      @summary = { "result" => "Passed", "passedTests" => 1, "failedTests" => 0, "skippedTests" => 0 }
      @entitlements = {}
    end

    def run!(*command, env: {})
      commands << command
      super if command.first == "ditto"
    end

    def xcode!(*args, log:, env: {})
      commands << ["xcodebuild", *args]
      case args.first
      when "archive"
        path = args[args.index("-archivePath") + 1]
        FileUtils.mkdir_p(File.join(path, "Products"))
        FileUtils.cp_r(artifacts, File.join(path, "Products/Applications"))
      when "-exportArchive"
        path = args[args.index("-exportPath") + 1]
        run!("ditto", "-c", "-k", "--keepParent", artifacts, File.join(path, "HEX.ipa"))
      end
    end

    def read!(*args, input: "")
      case args.first
      when "codesign"
        entitlements.fetch(File.basename(args.last)).to_json
      when "xcrun"
        summary.to_json
      else
        super
      end
    end
  end

  def setup
    @temp = Dir.mktmpdir("zvukey-tests-")
    @root = File.join(@temp, "repo", "ios")
    @payload = File.join(@temp, "Payload")
    FileUtils.mkdir_p(@root)
    @app = Fixture.new(@root)
    @app.artifacts = @payload
    @bundles = { "HEX.app" => ID, "HEXKeyboard.appex" => "#{ID}.keyboard", "HEXWidgets.appex" => "#{ID}.widgets" }
    @bundles.each do |name, id|
      info = { "DTPlatformName" => "iphoneos", "CFBundleIdentifier" => id, "CFBundleVersion" => "42",
               "CFBundleShortVersionString" => "1.2.3" }
      info["JexBundlePrefix"] = ID unless id.end_with?(".widgets")
      info["CFBundleURLTypes"] = [{ "CFBundleURLSchemes" => ["#{ID}.dictation"] }] if id == ID
      if id != ID
        point = id.end_with?(".widgets") ? "com.apple.widgetkit-extension" : "com.apple.keyboard-service"
        info["NSExtension"] = { "NSExtensionPointIdentifier" => point }
      end
      if id == "#{ID}.keyboard"
        info["CFBundlePackageType"] = "XPC!"
        info["NSExtension"]["NSExtensionPrincipalClass"] = "HEXKeyboard.KeyboardViewController"
        info["NSExtension"]["NSExtensionAttributes"] = {
          "IsASCIICapable" => true, "PrimaryLanguage" => "mul", "RequestsOpenAccess" => true
        }
      end
      path = bundle(name)
      FileUtils.mkdir_p(path)
      File.write(File.join(path, "Info.plist"), info.to_json)
      @app.entitlements[name] = { "application-identifier" => "#{TEAM}.#{id}", "beta-reports-active" => true,
                                  "com.apple.developer.team-identifier" => TEAM,
                                  "com.apple.security.application-groups" => ["group.#{ID}"] }
    end
    @environment = ENV.to_h.slice("SIM_UDID", "ZVUKEY_ASC_KEY_JSON", "ZVUKEY_COMPACT_ULTRA")
    ENV.delete("ZVUKEY_COMPACT_ULTRA")
    ENV["SIM_UDID"] = "00000000-0000-0000-0000-000000000000"
    ENV.delete("ZVUKEY_ASC_KEY_JSON")
  end

  def teardown
    %w[SIM_UDID ZVUKEY_ASC_KEY_JSON ZVUKEY_COMPACT_ULTRA].each { |key| ENV[key] = @environment[key] }
    FileUtils.remove_entry(@temp)
  end

  def bundle(name = "HEX.app")
    app = File.join(@payload, "HEX.app")
    name == "HEX.app" ? app : File.join(app, "PlugIns", name)
  end

  def profile(team: TEAM, bundle_id: ID, shared: true)
    path = File.join(@root, ZvuKey::PROFILE)
    FileUtils.mkdir_p(File.dirname(path))
    File.write(path, { team: team, bundle_id: bundle_id, shared: shared }.to_json)
  end

  def archive(signed: false, **options)
    result = nil
    capture_io { result = @app.archive!(RELEASE.merge(options), signed: signed) }
    result
  end

  def test_runner_requires_a_simulator_and_real_results
    capture_io { @app.test! }
    assert_includes @app.commands.last, "platform=iOS Simulator,id=#{ENV.fetch('SIM_UDID')}"
    @app.summary["passedTests"] = 0
    capture_io { assert_raises(ZvuKey::Error) { @app.test! } }
    @app.summary["passedTests"] = 1
    @app.summary["failedTests"] = 1
    capture_io { assert_raises(ZvuKey::Error) { @app.test! } }
    ENV["SIM_UDID"] = "generic/platform=iOS"
    assert_raises(ZvuKey::Error) { @app.test! }
  end

  def test_compact_build_is_explicit_and_has_the_same_inputs_in_tests_and_archives
    ENV["ZVUKEY_COMPACT_ULTRA"] = "1"
    assert_raises(ZvuKey::Error) { capture_io { @app.test! } }
    profile
    capture_io { @app.test! }
    install_notice("HEX.app")
    install_notice("HEXKeyboard.appex")
    archive
    projects = @app.commands.select { |cmd| cmd.include?("scripts/personal-project.py") }
    assert_equal 2, projects.size
    projects.each { |cmd| assert_includes cmd, "--compact-ultra" }
  end

  def test_compact_artifact_rejects_missing_or_unexpected_support_and_bundled_weights
    profile
    ENV["ZVUKEY_COMPACT_ULTRA"] = "true"
    assert_raises(ZvuKey::Error) { capture_io { @app.test! } }
    ENV["ZVUKEY_COMPACT_ULTRA"] = "1"
    install_notice("HEX.app")
    assert_match(/Missing or stale/, assert_raises(ZvuKey::Error) { archive }.message)
    FileUtils.remove_entry(File.join(@root, "build", "testflight", "unsigned"))
    ENV["ZVUKEY_COMPACT_ULTRA"] = "0"
    assert_match(/Unexpected Compact/, assert_raises(ZvuKey::Error) { archive }.message)
    FileUtils.remove_entry(File.join(@root, "build", "testflight", "unsigned"))
    install_notice("HEXKeyboard.appex")
    ENV["ZVUKEY_COMPACT_ULTRA"] = "1"
    FileUtils.mkdir_p(File.join(bundle("HEXKeyboard.appex"), "Folded.mlmodelc"))
    error = assert_raises(ZvuKey::Error) { archive }
    assert_match(/model weights/, error.message)
  end

  def install_notice(name)
    file = "CompactUltra-v1.txt"
    source = File.join(@root, "benchmark", "compact-ultra", file)
    FileUtils.mkdir_p(File.dirname(source))
    File.write(source, "Test credit")
    FileUtils.cp(source, File.join(bundle(name), file))
  end

  def test_dev_only_fails_on_skip_or_extra_tests
    capture_io { @app.test!(dev_only: true) }
    assert_includes @app.commands.last, "-only-testing:#{ZvuKey::DEV_TEST}"
    say = @app.commands.find { |args| args.first == "say" }
    assert_includes say, "-o"
    [[0, 1], [2, 0], [1, 1]].each do |passed, skipped|
      @app.summary.update("passedTests" => passed, "skippedTests" => skipped)
      capture_io { assert_raises(ZvuKey::Error) { @app.test!(dev_only: true) } }
    end
  end

  def test_bad_release_numbers_stop_before_any_commands
    [nil, "1", "1.2", "1.02.3", "1.2.3\n", "1.2.3/../../x"].each do |version|
      assert_raises(ZvuKey::Error) { archive(version: version) }
    end
    [nil, "-1", "0", "01", "2.3", "1 -allowProvisioningUpdates"].each do |build|
      assert_raises(ZvuKey::Error) { archive(build: build) }
    end
    assert_empty @app.commands
  end

  def test_unsigned_archive_is_release_only_and_never_exported
    path = archive
    assert path.end_with?("/unsigned/ZvuKey-1.2.3-42.xcarchive")
    commands = @app.commands.select { |cmd| cmd.first == "xcodebuild" }
    assert_equal 1, commands.size
    %w[archive Release HEXMobile generic/platform=iOS CODE_SIGNING_ALLOWED=NO
       MARKETING_VERSION=1.2.3 CURRENT_PROJECT_VERSION=42].each { |arg| assert_includes commands.first, arg }
    refute_includes commands.first, "-allowProvisioningUpdates"
    assert_raises(ZvuKey::Error) { archive }
    assert_raises(ZvuKey::Error) { @app.upload_options!(RELEASE) }
  end

  def test_personal_project_must_use_the_shared_release_identity
    assert_raises(ZvuKey::Error) { archive(signed: true) }
    [{ team: "" }, { team: 1234567890 }, { bundle_id: "net.example.other" }, { shared: false }].each do |settings|
      profile(**settings)
      assert_raises(ZvuKey::Error) { archive }
      assert_raises(ZvuKey::Error) { archive(signed: true) }
    end
    File.write(File.join(@root, ZvuKey::PROFILE), "invalid")
    assert_raises(ZvuKey::Error) { archive }
    assert_empty @app.commands
  end

  def test_local_resources_are_rejected_before_build
    ZvuKey::PRIVATE_INPUTS.each do |relative|
      path = File.join(@root, relative)
      FileUtils.mkdir_p(File.dirname(path))
      FileUtils.touch(path)
      assert_raises(ZvuKey::Error) { archive }
      File.unlink(path)
    end
    assert_empty @app.commands
  end

  def test_archive_checks_all_embedded_bundles
    @bundles.each_key do |name|
      path = File.join(bundle(name), "Info.plist")
      original = File.read(path)
      fields = %w[CFBundleIdentifier CFBundleVersion CFBundleShortVersionString DTPlatformName]
      fields << "JexBundlePrefix" unless name == "HEXWidgets.appex"
      fields += %w[CFBundleURLTypes BellhopReportKey] if name == "HEX.app"
      fields.each do |field|
        value = field == "CFBundleURLTypes" ? [] : "unexpected"
        File.write(path, JSON.parse(original).merge(field => value).to_json)
        assert_raises(ZvuKey::Error) { check_app }
        File.write(path, original)
      end
    end
    widgets = File.join(bundle("HEXWidgets.appex"), "Info.plist")
    FileUtils.cp(File.join(bundle("HEXKeyboard.appex"), "Info.plist"), widgets)
    assert_raises(ZvuKey::Error) { check_app }
    Dir.mkdir(File.join(bundle, "PlugIns/Unexpected.appex"))
    assert_raises(ZvuKey::Error) { check_app }
    assert_raises(ZvuKey::Error) { @app.send(:check_app!, @root, RELEASE) }
  end

  def test_keyboard_launch_metadata_must_match_the_shipping_extension
    path = File.join(bundle("HEXKeyboard.appex"), "Info.plist")
    original = File.read(path)
    check_app
    [
      [%w[CFBundlePackageType], "APPL"],
      [%w[NSExtension], "invalid"],
      [%w[NSExtension NSExtensionPointIdentifier], "com.apple.widgetkit-extension"],
      [%w[NSExtension NSExtensionPrincipalClass], "$(PRODUCT_MODULE_NAME).KeyboardViewController"],
      [%w[NSExtension NSExtensionPrincipalClass], "HEXKeyboard.WrongController"],
      [%w[NSExtension NSExtensionAttributes], []],
      [%w[NSExtension NSExtensionAttributes IsASCIICapable], false],
      [%w[NSExtension NSExtensionAttributes PrimaryLanguage], "en-US"],
      [%w[NSExtension NSExtensionAttributes RequestsOpenAccess], "true"]
    ].each do |keys, invalid|
      plist = JSON.parse(original)
      parent = keys[0...-1].reduce(plist) { |dict, key| dict.fetch(key) }
      parent[keys.last] = invalid
      File.write(path, plist.to_json)
      assert_raises(ZvuKey::Error, keys.last) { check_app }
      parent.delete(keys.last)
      File.write(path, plist.to_json)
      assert_raises(ZvuKey::Error, "Missing #{keys.last}") { check_app }
    end
  end

  def test_embedded_private_data_and_accidental_signatures
    %w[gigaam.gguf jex-lm.bin JexDictationRelay.plist _CodeSignature embedded.mobileprovision].each do |name|
      path = File.join(bundle("HEXKeyboard.appex"), name)
      FileUtils.touch(path)
      assert_raises(ZvuKey::Error) { check_app }
      File.unlink(path)
    end
    check_app
  end

  def test_signed_export_stays_local_and_upload_uses_the_exact_checked_artifact
    profile
    ipa = archive(signed: true)
    assert ipa.end_with?("/signed/ZvuKey-1.2.3-42.ipa")
    assert File.file?(ipa)
    refute_includes @app.commands.flatten, "CODE_SIGNING_ALLOWED=NO"
    refute_includes @app.commands.flatten, "-allowProvisioningUpdates"
    export = @app.send(:plist!, File.join(__dir__, "ExportOptions.plist"))
    assert_equal "app-store-connect", export["method"]
    assert_equal "export", export["destination"]
    assert_equal false, export["manageAppVersionAndBuildNumber"]

    assert_raises(ZvuKey::Error) { @app.upload_options!(RELEASE) }
    internal = File.join(@root, "private.json")
    File.write(internal, "{}")
    ENV["ZVUKEY_ASC_KEY_JSON"] = internal
    assert_raises(ZvuKey::Error) { @app.upload_options!(RELEASE) }
    external = File.join(@temp, "api-key.json")
    File.symlink(internal, external)
    ENV["ZVUKEY_ASC_KEY_JSON"] = external
    assert_raises(ZvuKey::Error) { @app.upload_options!(RELEASE) }
    File.unlink(external)
    File.write(external, "{}")
    assert_raises(ZvuKey::Error) { @app.upload_options!(RELEASE.merge(build: "43")) }
    options = @app.upload_options!(RELEASE)
    assert_equal ipa, options[:ipa]
    assert_equal ID, options[:app_identifier]
    assert_equal external, options[:api_key_path]
    assert options[:skip_submission]
    assert options[:skip_waiting_for_build_processing]
    refute options[:distribute_only]
    refute options[:submit_beta_review]
    refute options[:distribute_external]
    refute options[:notify_external_testers]
    # Validate the option names and types with the locked Fastlane release.
    # Creating a configuration never invokes the upload action.
    require "fastlane"
    require "fastlane/actions/upload_to_testflight"
    schema = Fastlane::Actions::UploadToTestflightAction.available_options
    config = FastlaneCore::Configuration.create(schema, options)
    assert_equal ipa, config[:ipa]
    assert_equal external, config[:api_key_path]
    File.rename(ipa, ipa.sub("-42.ipa", "-43.ipa"))
    assert_raises(ZvuKey::Error) { @app.upload_options!(RELEASE.merge(build: "43")) }
  end

  def test_bad_team_app_debug_flag_and_mismatched_groups_block_delivery
    @app.entitlements.each do |name, values|
      invalid = { "com.apple.developer.team-identifier" => "other", "get-task-allow" => true,
                  "application-identifier" => "#{TEAM}.other" }
      invalid["beta-reports-active"] = false if name == "HEX.app"
      invalid["com.apple.security.application-groups"] = [] unless name == "HEXWidgets.appex"
      invalid.each do |key, value|
        @app.entitlements[name] = values.merge(key => value)
        assert_raises(ZvuKey::Error) { check_app(team: TEAM) }
        @app.entitlements[name] = values
      end
    end
    check_app(team: TEAM)
  end

  private

  def check_app(team: nil)
    @app.send(:check_app!, @payload, RELEASE, unsigned: team.nil?, team: team)
  end
end
