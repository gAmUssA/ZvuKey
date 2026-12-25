import FluidAudio
import Foundation
@testable import HEX
import os

/// Speech models of a test's own: preferences in its defaults suite, files in a temporary
/// folder, and downloads that only count their starts.
@MainActor
final class IsolatedSpeechModels {
    let defaults: UserDefaults
    let root = FileManager.default.temporaryDirectory
        .appendingPathComponent("hex.models.\(UUID().uuidString)", isDirectory: true)
    private let transfers = OSAllocatedUnfairLock(initialState: 0)
    private(set) var keyboardDownloads = 0
    private(set) var ultraLoads = 0
    var ultraLoadError: Error?
    private(set) lazy var environment = makeEnvironment()

    init(defaults: UserDefaults) {
        self.defaults = defaults
    }

    deinit {
        try? FileManager.default.removeItem(at: root)
    }

    var ultraTransfers: Int { transfers.withLock { $0 } }
    var ultraFolder: URL { environment.ultraDirectory }

    func installUltra(compiled: Bool = true) throws {
        try ParakeetUltraModel.writeStubCompleteModel(in: ultraFolder)
        if compiled {
            ParakeetCompileRecord(key: ParakeetUltraTranscriber.compileRecordKey, defaults: defaults).markCurrent()
        }
    }

    private func makeEnvironment() -> SpeechModelEnvironment {
        let transfers = transfers
        let ultra = root.appendingPathComponent(SpeechModelStore.parakeetUltraFolder, isDirectory: true)
        // On Wi-Fi as far as the rules know; nothing here opens a connection.
        let network = SpeechModelDownloadNetwork(defaults: defaults, isUnmetered: true, watchesConnection: false)
        return SpeechModelEnvironment(
            multilingual: MultilingualParakeetSettings(defaults: defaults),
            cohereNano: CohereNanoSettings(defaults: defaults),
            keyboard: KeyboardParakeetSettings(defaults: defaults),
            loadDefaults: defaults,
            englishDirectory: root.appendingPathComponent(SpeechModelStore.parakeetV2Folder, isDirectory: true),
            ultraDirectory: ultra,
            cohereNanoDownload: CohereNanoDownload(
                defaults: defaults,
                network: network,
                isInstalled: { false },
                mayAutoDownloadInProcess: { false },
                install: { _, _ in throw CancellationError() },
                remove: { 0 },
                removePartial: {}
            ),
            isCohereNanoInstalled: { false },
            removePartialCohereNano: {},
            network: network,
            makeUltraDownload: {
                ParakeetUltraDownload(directory: ultra, backoff: { _ in 0 }, transfer: { _, _ in
                    transfers.withLock { $0 += 1 }
                    // Under way until something stops it.
                    try await Task.sleep(for: .seconds(3600))
                })
            },
            makeUltra: { [weak self] language in
                self?.ultraLoads += 1
                return StubUltra(languageIdentifier: language, error: self?.ultraLoadError)
            },
            makeCohereNano: { language, _ in StubUltra(engine: .cohereNano, languageIdentifier: language, error: nil) },
            startKeyboardDownload: { [weak self] in self?.keyboardDownloads += 1 },
            moveLegacyDownloads: {}
        )
    }
}

private actor StubUltra: LocalTranscribing {
    nonisolated let engine: DictationEngine
    nonisolated let displayName = "Stub Ultra"
    let languageName = "English"
    let languageIdentifier: String
    private let error: Error?

    init(engine: DictationEngine = .parakeetUltra, languageIdentifier: String, error: Error?) {
        self.engine = engine
        self.languageIdentifier = languageIdentifier
        self.error = error
    }

    func prepare(progressHandler: @escaping @Sendable (ModelPreparationProgress) -> Void) async throws {
        if let error { throw error }
        progressHandler(ModelPreparationProgress(fractionCompleted: 1, detail: "Ready"))
    }

    func transcribe(_: URL) async throws -> String { "" }
}
