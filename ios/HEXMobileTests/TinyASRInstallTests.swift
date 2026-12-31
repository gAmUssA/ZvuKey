import Foundation
@testable import HEX
import Testing

struct TinyASRInstallTests {
    private static let environment = ProcessInfo.processInfo.environment

    private var root: URL { FileManager.default.temporaryDirectory.appending(path: UUID().uuidString) }

    @MainActor @Test func onlyAnExplicitSupportedLanguageCanOptIn() throws {
        let suite = "TinyASRSettings." + UUID().uuidString
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let settings = KeyboardPackSettings(.tinyASR, defaults: defaults)
        let existing = LanguageSettings(defaults: defaults)
        existing.gigaAMModel = .developer
        existing.chooseDictationLanguage("ru-RU")
        #expect(settings.preferred == nil)
        #expect(KeyboardPackSettings(.tinyASR, defaults: nil).language == nil)
        for invalid in ["", "auto", "en,ru", "de", "ru-RU"] {
            defaults.set(invalid, forKey: KeyboardPack.tinyASR.key)
            #expect(settings.preferred == nil)
        }
        for language in KeyboardPackLanguage.allCases {
            settings.language = language
            #expect(KeyboardPackSettings(.tinyASR, defaults: defaults).language == language)
            if #available(iOS 26.0, *) { #expect(settings.preferred == language) }
            #expect(language.locale.hasPrefix(language.rawValue))
            #expect(!language.name.isEmpty)
        }
        #expect(existing.gigaAMModel == .developer)
        #expect(existing.dictationLanguage == "ru-RU")
        existing.setEnglishOnly(true)
        #expect(settings.preferred == nil)
        settings.language = nil
        #expect(defaults.object(forKey: KeyboardPack.tinyASR.key) == nil)
    }

    @Test func artifactContracts() {
        #expect(TinyASRInstaller.downloadBytes == 35_337_796)
        for item in TinyASRPack.File.allCases {
            #expect(item.download.scheme == "https")
            #expect(item.download.host == "huggingface.co")
            #expect(item.download.lastPathComponent == item.rawValue + ".gz")
            #expect(item.download.path.contains("/0b8ad96c026b90e3d47e20fa2b3d7b0c87a68239/"))
        }
        #expect(TinyASRPack.panelPin(layout: 4) == nil)
        #expect(TinyASRPack.panelPin(layout: 1)?.sha256 != TinyASRPack.panelPin(layout: 2)?.sha256)
        #expect(TinyASRPack.panelPin(layout: 3)?.bytes == 33_539_920)
        let shared = TinyASRPack(root: root)
        #expect(!shared.hasFiles)
        #expect(throws: TinyASRError.integrity) { try shared.verify() }
    }

    @Test func cancellationAndInvalidPayloadsDoNotPublish() async throws {
        let directory = root
        defer { try? FileManager.default.removeItem(at: directory) }
        let installer = TinyASRInstaller(pack: .init(root: directory))
        try FileManager.default.createDirectory(at: installer.staging, withIntermediateDirectories: true)
        #expect(installer.staging.deletingLastPathComponent().path == directory.path)
        await #expect(throws: TinyASRError.integrity) {
            try await installer.install { _, destination, _ in try Data("bad".utf8).write(to: destination) }
        }
        #expect(!installer.hasFiles)
        await #expect(throws: CancellationError.self) {
            try await installer.install { _, _, _ in throw CancellationError() }
        }
        #expect(!installer.hasFiles)
        try installer.remove()
        try installer.remove()
    }

    @Test func inflationRejectsExpansionPastTheLimitAndWrongDigest() throws {
        let directory = root
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: false)
        defer { try? FileManager.default.removeItem(at: directory) }
        let archive = directory.appending(path: "fixture.gz")
        // gzip of "abc" with a zero timestamp.
        try Data([31, 139, 8, 0, 0, 0, 0, 0, 2, 3, 75, 76, 74, 6, 0, 194, 65, 36, 53, 3, 0, 0, 0]).write(to: archive)
        let digest = "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad"
        let target = directory.appending(path: "valid")
        try TinyASRInstaller.inflate(archive, to: target, pin: .init(bytes: 3, sha256: digest))
        #expect(try Data(contentsOf: target) == Data("abc".utf8))
        for count in [2, 3, 4] {
            let file = directory.appending(path: String(count))
            let pin = ModelFilePin(bytes: Int64(count), sha256: count == 3 ? "wrong" : digest)
            #expect(throws: TinyASRError.integrity) { try TinyASRInstaller.inflate(archive, to: file, pin: pin) }
        }
    }

    @Test(.enabled(if: environment["ZVUKEY_TINYASR_FIXTURES"] != nil))
    @MainActor func realLocalPackPublishVerifyDamageAndRemove() async throws {
        let directory = root
        defer { try? FileManager.default.removeItem(at: directory) }
        let source = try URL(filePath: #require(Self.environment["ZVUKEY_TINYASR_FIXTURES"]))
        let pack = TinyASRPack(root: directory)
        let installer = TinyASRInstaller(pack: pack)
        try await installer.install { item, destination, previous in
            #expect(!pack.exists)
            #expect(previous == (item == .recognizer ? 0 : 33_400_935))
            try FileManager.default.copyItem(at: source.appending(path: item.rawValue + ".gz"), to: destination)
        }
        #expect(pack.hasFiles && installer.hasFiles)
        #expect(try pack.directory.resourceValues(forKeys: [.isExcludedFromBackupKey]).isExcludedFromBackup == true)
        let contents = try FileManager.default.contentsOfDirectory(atPath: pack.directory.path)
        #expect(Set(contents) == ["en-ru-uk.tzf", "silero_vad.onnx", "en-ru-uk.zkpanels"])
        await #expect(throws: CocoaError.self) {
            try await installer.install { _, _, _ in Issue.record("A published pack cannot be overwritten") }
        }
        try pack.verify()
        let suite = UUID().uuidString
        let store = try #require(UserDefaults(suiteName: suite))
        defer { store.removePersistentDomain(forName: suite) }
        let settings = KeyboardPackSettings(.tinyASR, defaults: store)
        let download = KeyboardPackDownload(.tinyASR, root: directory, defaults: store)
        await download.checkFiles()
        #expect(download.installed && !download.needsRepair)
        #expect(download.activeLanguage == nil)
        if #available(iOS 26.0, *) {
            download.select(.ukrainian)
            #expect(download.activeLanguage == .ukrainian)
            settings.loadGuard.setAside()
            download.refresh()
            #expect(download.paused)
            download.select(.ukrainian)
            #expect(!download.paused)
        }
        let damaged = try FileHandle(forWritingTo: pack.panels)
        try damaged.write(contentsOf: Data([0]))
        try damaged.close()
        #expect(pack.hasFiles)
        #expect(throws: TinyASRError.integrity) { _ = try TinyASRModel(pack: pack) }
        await download.checkFiles()
        #expect(download.needsRepair && !download.installed)
        #expect(download.activeLanguage == nil)
        download.select(.russian)
        #expect(settings.language != .russian)
        download.remove()
        #expect(settings.language == nil)
        #expect(!installer.hasFiles)
    }

    @Test(.enabled(if: environment["ZVUKEY_TINYASR_DOWNLOAD"] == "1"))
    func verifyRemoteInstall() async throws {
        let directory = root
        defer { try? FileManager.default.removeItem(at: directory) }
        let installer = TinyASRInstaller(pack: .init(root: directory))
        try await installer.download(cellular: false) { _ in }
        try installer.pack.verify()
        try installer.remove()
    }
}
