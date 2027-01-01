import FluidAudio
@testable import HEX
import XCTest

/// Parakeet Ultra switched on, off and interrupted, with a test's own preferences and files.
@MainActor
final class SpeechModelIsolationTests: XCTestCase {
    private var suiteName = ""
    private var defaults: UserDefaults!
    private var models: IsolatedSpeechModels!
    private var factoryCalls = 0

    override func setUp() async throws {
        suiteName = "hex.tests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        models = IsolatedSpeechModels(defaults: defaults)
        factoryCalls = 0
        LanguageSettings(defaults: defaults).dictationLanguage = "en-US"
        try XCTSkipUnless(MultilingualParakeetSettings.fits(), "Ultra needs more memory than this device has")
    }

    override func tearDown() async throws {
        models = nil
        defaults.removePersistentDomain(forName: suiteName)
    }

    func testUltraOnWithItsFilesLoadsBesideTheUsualEngineWithoutADownload() async throws {
        try models.installUltra()
        models.environment.multilingual.isEnabled = true
        let controller = makeController()
        controller.prepareModel()
        try await waitForController { controller.engine == .parakeetUltra && controller.phase == .ready }
        XCTAssertEqual(factoryCalls, 1, "the usual engine dictates first")
        XCTAssertEqual(models.ultraLoads, 1)
        XCTAssertEqual(models.ultraTransfers, 0)

        // Off again: the usual engine comes back and the complete copy stays.
        models.environment.multilingual.isEnabled = false
        controller.multilingualParakeetChanged()
        try await waitForController { controller.engine == .appleSpeech && controller.phase == .ready }
        XCTAssertEqual(factoryCalls, 2)
        XCTAssertTrue(models.environment.isUltraDownloaded)
        XCTAssertEqual(models.ultraTransfers, 0)
    }

    func testMobileConsentStartsOnlyTheWaitingUltraTransferAndEndsWhenSwitchingBack() async throws {
        let network = models.environment.network
        network.report(unmetered: false)
        models.environment.multilingual.isEnabled = true
        let controller = makeController()
        controller.prepareModel()
        try await waitForController { controller.phase == .ready && controller.multilingualDownload.isWaitingForWiFi }
        XCTAssertEqual(models.ultraTransfers, 0)
        controller.useMobileDataForMultilingualParakeet()
        controller.useMobileDataForMultilingualParakeet()
        try await waitForController { self.models.ultraTransfers == 1 }
        XCTAssertTrue(network.usesMobileData(for: .multilingual))
        XCTAssertFalse(network.usesMobileData(for: .english))
        XCTAssertEqual(controller.engine, .appleSpeech)
        controller.turnOffMultilingualParakeet()
        try await waitForController { controller.multilingualDownload.state == .idle }
        XCTAssertNil(network.mobileDataModel)
        controller.useMobileDataForMultilingualParakeet()
        XCTAssertNil(network.mobileDataModel)
        XCTAssertEqual(models.ultraTransfers, 1)
    }

    func testStaleMobileButtonCannotAuthorizeAnInactiveOrInstalledModel() throws {
        let network = models.environment.network
        network.report(unmetered: false)
        let controller = makeController()
        controller.multilingualDownload.waitForWiFi()
        controller.useMobileDataForMultilingualParakeet()
        XCTAssertNil(network.mobileDataModel)

        models.environment.multilingual.isEnabled = true
        let languages = LanguageSettings(defaults: defaults)
        languages.gigaAMModel = .developer
        controller.useMobileDataForMultilingualParakeet()
        XCTAssertNil(network.mobileDataModel)
        languages.gigaAMModel = nil
        try models.installUltra()
        controller.useMobileDataForMultilingualParakeet()
        XCTAssertNil(network.mobileDataModel)
        XCTAssertEqual(models.ultraTransfers, 0)
    }

    func testUltraOnWithoutItsFilesStartsOneControlledDownload() async throws {
        models.environment.multilingual.isEnabled = true
        let controller = makeController()
        controller.prepareModel()
        try await waitForController { controller.phase == .ready && self.models.ultraTransfers == 1 }
        XCTAssertEqual(controller.engine, .appleSpeech, "dictation keeps working meanwhile")
        XCTAssertEqual(models.ultraLoads, 0)

        // Interrupted part-way, then switched off: the partial goes and nothing starts again.
        let partial = models.ultraFolder.appendingPathComponent("weight.bin.partial")
        try FileManager.default.createDirectory(at: models.ultraFolder, withIntermediateDirectories: true)
        try Data([1]).write(to: partial)
        models.environment.multilingual.isEnabled = false
        controller.multilingualParakeetChanged()
        try await waitForController { !FileManager.default.fileExists(atPath: partial.path) }
        XCTAssertFalse(controller.multilingualDownload.isRunning)
        XCTAssertEqual(models.ultraTransfers, 1)
        XCTAssertEqual(factoryCalls, 1)
    }

    func testUltraOffNeverDownloadsOrLoads() async throws {
        models.environment.multilingual.isEnabled = false
        let controller = makeController()
        controller.prepareModel()
        try await waitForController { controller.phase == .ready }
        controller.syncMultilingualParakeet()
        controller.appMovedToBackground()
        controller.appBecameActive()
        await Task.yield()
        XCTAssertEqual(models.ultraTransfers, 0)
        XCTAssertEqual(models.ultraLoads, 0)
        XCTAssertEqual(controller.phase, .ready)
    }

    func testTwoInterruptedLoadsKeepTheUsualEngineUntilTryAgain() async throws {
        try models.installUltra()
        models.environment.multilingual.isEnabled = true
        for _ in 0 ..< 2 {
            models.environment.ultraGuard.begin()
            models.environment.ultraGuard.noteLaunch()
        }
        let controller = makeController()
        controller.prepareModel()
        try await waitForController { controller.phase == .ready }
        XCTAssertEqual(controller.engine, .appleSpeech)
        XCTAssertEqual(models.ultraLoads, 0)

        controller.retryMultilingualParakeet()
        try await waitForController { controller.engine == .parakeetUltra }
        XCTAssertEqual(models.ultraLoads, 1)
        XCTAssertEqual(models.ultraTransfers, 0)
    }

    func testAFailedLoadLeavesTheUsualEngineDictating() async throws {
        try models.installUltra()
        models.environment.multilingual.isEnabled = true
        models.ultraLoadError = ParakeetUltraTranscriber.TranscriberError.notEnoughMemory
        let controller = makeController()
        controller.prepareModel()
        try await waitForController { controller.multilingualDownload.isFailed }
        XCTAssertEqual(controller.phase, .ready)
        XCTAssertEqual(controller.engine, .appleSpeech)
        XCTAssertTrue(models.environment.ultraGuard.lastLoadWasInterrupted)
        XCTAssertTrue(models.environment.isUltraDownloaded, "a failed load keeps the files")
    }

    func testRemovingTheUnpickedModelStaysInsideTheTestsFolder() async throws {
        try models.installUltra()
        let english = models.environment.englishDirectory
        try FileManager.default.createDirectory(at: english, withIntermediateDirectories: true)
        SpeechModelStore.markComplete(english)
        models.environment.multilingual.isEnabled = true
        let controller = makeController()
        controller.prepareModel()
        try await waitForController { controller.engine == .parakeetUltra && controller.phase == .ready }
        XCTAssertFalse(FileManager.default.fileExists(atPath: english.path))
        XCTAssertTrue(models.environment.isUltraDownloaded)
    }

    private func makeController() -> DictationController {
        DictationController(
            keyboardBridge: KeyboardBridge(defaults: defaults),
            transcriberFactory: { [weak self] in
                self?.factoryCalls += 1
                return UsualEngine()
            },
            autoPrepareOnInit: false,
            languageSettings: LanguageSettings(defaults: defaults),
            models: models.environment
        )
    }
}

private actor UsualEngine: LocalTranscribing {
    nonisolated let engine: DictationEngine = .appleSpeech
    let languageName = "English"

    func prepare(progressHandler: @escaping @Sendable (ModelPreparationProgress) -> Void) async throws {
        progressHandler(ModelPreparationProgress(fractionCompleted: 1, detail: "Ready"))
    }

    func transcribe(_: URL) async throws -> String { "" }
}
