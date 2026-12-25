import Foundation
@testable import HEX
import Testing

struct CompactUltraInstallTests {
    private static let environment = ProcessInfo.processInfo.environment

    private func sandbox() throws -> URL {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: false)
        return directory
    }

    private func markInstalled(in root: URL) throws -> URL {
        let folder = CompactUltraModel.directory(in: root)
        let model = folder.appendingPathComponent("Folded.mlmodelc", isDirectory: true)
        try FileManager.default.createDirectory(at: model, withIntermediateDirectories: true)
        try Data([1]).write(to: model.appendingPathComponent("coremldata.bin"))
        #expect(CompactUltraModel.installedEncoder(in: root) == nil)
        try Data(repeating: 0, count: 64).write(to: folder.appendingPathComponent(".verified-v1"))
        #expect(CompactUltraModel.installedEncoder(in: root) == nil)
        try Data(CompactUltraInstaller.archive.sha256.utf8).write(to: folder.appendingPathComponent(".verified-v1"))
        return model
    }

    @Test func compactLoadDoesNotProveTheStandardEncoderWorks() throws {
        let suite = "CompactUltraLoad." + UUID().uuidString
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let settings = KeyboardParakeetSettings(defaults: defaults)
        settings.recordKeyboardLoad(multilingual: true, compact: true)
        #expect(settings.keyboardState?.state == .ready)
        #expect(!settings.hasLoadedOnce(multilingual: true))
        #expect(!settings.hasLoadedOnce(multilingual: false))
        settings.recordKeyboardLoad(multilingual: false, compact: false)
        #expect(settings.hasLoadedOnce(multilingual: false))
        #expect(!settings.hasLoadedOnce(multilingual: true))
        settings.recordKeyboardLoad(multilingual: true, compact: false)
        #expect(settings.hasLoadedOnce(multilingual: true))
        settings.recordKeyboardLoad(multilingual: true, compact: true)
        #expect(settings.hasLoadedOnce(multilingual: true))
    }

    @MainActor @Test func requiresExplicitTrialEvenOnEligiblePhones() throws {
        let root = try sandbox()
        let suite = "CompactUltraInstallTests." + UUID().uuidString
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer {
            defaults.removePersistentDomain(forName: suite)
            try? FileManager.default.removeItem(at: root)
        }
        let settings = CompactUltraSettings(defaults: defaults)
        let keyboard = KeyboardParakeetSettings(defaults: defaults)
        let languages = LanguageSettings(defaults: defaults)
        let ultra = MultilingualParakeetSettings(defaults: defaults)
        ultra.isEnabled = true
        languages.dictationLanguage = "ru-RU"
        defaults.set(77 << 20, forKey: KeyboardParakeetSettings.keyboardLimitKey)
        func select(ram: UInt64 = 5 << 30, stock: Bool = true, included: Bool = true) -> URL? {
            let plan = KeyboardParakeetPlan.current(
                defaults: defaults, preferred: ["ru-RU"], physicalMemory: ram,
                v2Downloaded: false, ultraDownloaded: stock
            )
            return settings.encoder(for: plan, included: included, root: root)
        }
        #expect(!settings.isEnabled)
        let model = try markInstalled(in: root)
        #expect(select() == nil)
        keyboard.setKeyboardState(.ready, multilingual: true)
        settings.isEnabled = true
        #expect(keyboard.keyboardState == nil)
        #expect(select(included: false) == nil)
        #expect(select(stock: false) == nil)
        #expect(select(ram: (5 << 30) - 1) == nil)
        if #available(iOS 26.0, *) {
            #expect(select() == model)
        } else {
            #expect(select() == nil)
            return
        }
        checkExclusions(defaults: defaults, model: model) { select() }
    }

    @MainActor private func checkExclusions(defaults: UserDefaults, model: URL, select: () -> URL?) {
        let settings = CompactUltraSettings(defaults: defaults)
        let keyboard = KeyboardParakeetSettings(defaults: defaults)
        let languages = LanguageSettings(defaults: defaults)
        let ultra = MultilingualParakeetSettings(defaults: defaults)
        let cohere = CohereNanoSettings(defaults: defaults)
        let two = TwoLanguageDictationSettings(defaults: defaults)
        two.isEnabled = true
        #expect(select() == nil)
        two.isEnabled = false
        cohere.isEnabled = true
        #expect(select() == nil)
        cohere.isEnabled = false
        languages.gigaAMModel = .developer
        #expect(select() == nil)
        languages.gigaAMModel = .multilingual
        #expect(select() == nil)
        languages.gigaAMModel = nil
        languages.setEnglishOnly(true)
        #expect(select() == nil)
        languages.setEnglishOnly(false)
        keyboard.isEnabled = false
        #expect(select() == nil)
        keyboard.isEnabled = true
        ultra.isEnabled = false
        #expect(select() == nil)
        ultra.isEnabled = true
        languages.dictationLanguage = "ja-JP"
        #expect(select() == nil)
        languages.dictationLanguage = "en-US"
        defaults.set(150 << 20, forKey: KeyboardParakeetSettings.keyboardLimitKey)
        #expect(select() == model)
        settings.isEnabled = false
        #expect(select() == nil)
        #expect(ultra.isEnabled && keyboard.isEnabled)
        #expect(CompactUltraSettings(defaults: nil).isEnabled == false)
    }

    @Test func badDownloadAndCancellationLeaveThePreviousInstallAlone() async throws {
        let root = try sandbox()
        defer { try? FileManager.default.removeItem(at: root) }
        let installer = CompactUltraInstaller(root: root)
        let model = try markInstalled(in: root)
        do {
            try await installer.install { try Data([0]).write(to: $0) }
            Issue.record("Unexpectedly accepted a truncated ZIP")
        } catch CompactUltraInstaller.Failure.integrity {}
        #expect(!FileManager.default.fileExists(atPath: installer.staging.path))
        #expect(CompactUltraModel.installedEncoder(in: root) == model)
        do {
            try await installer.install { destination in
                try Data([1]).write(to: destination)
                throw CancellationError()
            }
            Issue.record("Cancelled install returned a model")
        } catch is CancellationError {}
        #expect(!FileManager.default.fileExists(atPath: installer.staging.path))
        #expect(CompactUltraModel.installedEncoder(in: root) == model)
        try FileManager.default.removeItem(at: model)
        #expect(CompactUltraModel.installedEncoder(in: root) == nil)
        try installer.remove()
        try installer.remove()
        #expect(!FileManager.default.fileExists(atPath: installer.target.path))
    }

    @MainActor @Test func removingTheTrialDisablesItAndLeavesTheBaseModel() throws {
        let root = try sandbox()
        let suite = "CompactUltraRemove." + UUID().uuidString
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer {
            defaults.removePersistentDomain(forName: suite)
            try? FileManager.default.removeItem(at: root)
        }
        let installer = CompactUltraInstaller(root: root)
        let settings = CompactUltraSettings(defaults: defaults)
        let download = CompactUltraDownload(installer: installer, settings: settings)
        let stock = root.appendingPathComponent(SpeechModelStore.parakeetUltraFolder)
        try FileManager.default.createDirectory(at: stock, withIntermediateDirectories: true)
        SpeechModelStore.markComplete(stock)
        download.setEnabled(true)
        #expect(!settings.isEnabled)
        _ = try markInstalled(in: root)
        download.refresh()
        #expect(download.installed && !download.enabled)
        download.setEnabled(true)
        #expect(settings.isEnabled && download.enabled)
        download.remove()
        #expect(!settings.isEnabled && !download.hasFiles && !download.installed)
        #expect(SpeechModelStore.isComplete(stock))
    }

    @Test(.enabled(if: environment["ZVUKEY_COMPACT_DOWNLOAD"] == "1"))
    func verifyPublicAssetAndCompileOnDevice() async throws {
        let root = try sandbox()
        defer { try? FileManager.default.removeItem(at: root) }
        let installer = CompactUltraInstaller(root: root)
        try await installer.download(cellular: false) { _ in }
        let encoder = try #require(CompactUltraModel.installedEncoder(in: root))
        #expect(encoder.lastPathComponent == "Folded.mlmodelc")
        #expect(try installer.target.resourceValues(forKeys: [.isExcludedFromBackupKey]).isExcludedFromBackup == true)
        #expect(!FileManager.default.fileExists(atPath: installer.staging.path))
        let names = try FileManager.default.contentsOfDirectory(atPath: installer.target.path)
        #expect(Set(names) == [".verified-v1", "Folded.mlmodelc"])
        try installer.remove()
        #expect(CompactUltraModel.installedEncoder(in: root) == nil)
    }
}
