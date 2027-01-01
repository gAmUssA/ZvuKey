@testable import HEX
import XCTest

@MainActor
final class DictationTestSessionTests: XCTestCase {
    private let suite = "test.dictation.\(UUID().uuidString)"
    private let audio = FakeAudioManager()
    private let recognizer = ControlledTranscriber(engine: .gigaAM(.developer))
    private let trial = DictationTest()
    private var controller: DictationController!
    private var models: IsolatedSpeechModels!

    override func setUp() async throws {
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        models = IsolatedSpeechModels(defaults: defaults)
        controller = DictationController(
            audio: audio, keyboardBridge: KeyboardBridge(defaults: defaults),
            astra: AstraDictation(defaults: defaults), transcriber: recognizer,
            autoPrepareOnInit: false, onboardingDefaults: defaults,
            cleanupSettings: .init(defaults: defaults), cleanupTaggerSettings: .init(defaults: defaults),
            customVocabularySettings: .init(defaults: defaults), lowercaseSettings: .init(defaults: defaults),
            listSettings: .init(defaults: defaults), punctuationSettings: .init(defaults: defaults),
            numberSettings: .init(defaults: defaults), periodSettings: .init(defaults: defaults),
            reviewSettings: .init(defaults: defaults), hinglishSettings: .init(defaults: defaults),
            greeklishSettings: .init(defaults: defaults), typingJournalSettings: .init(defaults: defaults),
            learnedDictationCorrections: { _ in [] }, languageSettings: LanguageSettings(defaults: defaults),
            models: models.environment
        )
        controller.transition(model: .ready)
        controller.isModelReady = true
        controller.transcriptionLanguageID = "ru-RU"
        controller.setStyle(.verbatim)
    }

    override func tearDown() async throws {
        controller?.closeTest(trial)
        controller?.cancelCurrentJob()
        controller = nil
        models = nil
        UserDefaults(suiteName: suite)?.removePersistentDomain(forName: suite)
    }

    func testTrialIsLocalAndDoesNotReplaceHomeOrReachTheKeyboard() async throws {
        controller.transcript = "Earlier Home result"
        let previous = DictationStats(engine: .appleSpeech, language: "en-US", seconds: 2, latency: .seconds(1))
        controller.transcriptStats = previous
        await recognizer.setCannedOutput("Встретимся у станции.")
        audio.nextCaptureDuration = 1
        let capture = try await recordTest()
        let writer = try KeyboardPCMFile(url: capture.url, inputSampleRate: 16000)
        writer.append(Data(count: 32000))
        XCTAssertEqual(try writer.finish(), 16000)
        controller.transcriptionLanguageID = "en-US"
        controller.finishFromApp()
        try await waitForController { self.controller.phase == .ready }
        let result = try XCTUnwrap(trial.result)
        XCTAssertEqual(result.text, "Встретимся у станции.")
        XCTAssertNil(result.beforeFormatting)
        XCTAssertEqual(result.stats.modelName, "GigaAM Dev")
        XCTAssertEqual(result.stats.language, "ru-RU")
        XCTAssertEqual(result.stats.seconds, 1)
        XCTAssertEqual(trial.playback, .ready)
        XCTAssertFalse(FileManager.default.fileExists(atPath: capture.url.path))
        XCTAssertEqual(controller.transcript, "Earlier Home result")
        XCTAssertEqual(controller.transcriptStats, previous)
        XCTAssertNil(controller.keyboardBridge.snapshot().transcript)
        XCTAssertEqual(controller.keyboardBridge.successfulDictationCount, 0)
        XCTAssertFalse(controller.keyboardSessionEnabled)
        controller.closeTest(trial)
        XCTAssertNil(controller.activeTest)
        XCTAssertNil(trial.result)
        XCTAssertEqual(trial.playback, .unavailable)
    }

    func testOriginalWordsStayInTheTestAndOnlyAppearWhenDifferent() {
        let stats = DictationStats(engine: .appleSpeech, language: "en-US", seconds: 1.4, latency: .seconds(1))
        trial.complete(text: "At 6.", raw: "  At six. ", stats: stats, clip: nil)
        XCTAssertEqual(trial.result?.beforeFormatting, "At six.")
        XCTAssertEqual(trial.result?.text, "At 6.")
        XCTAssertNil(controller.transcriptStats)
        trial.complete(text: "At 6.", raw: "At 6.\n", stats: stats, clip: nil)
        XCTAssertNil(trial.result?.beforeFormatting)
        trial.clear()
        XCTAssertNil(trial.result)
    }

    func testNoSpeechAndErrorsDoNotReuseTheLastResult() async throws {
        _ = try await recordTest()
        controller.finishFromApp()
        try await waitForController { self.controller.phase == .ready }
        XCTAssertNotNil(trial.result)
        XCTAssertEqual(trial.playback, .unavailable, "An invalid WAV must not hide the transcript")
        audio.nextCaptureDuration = 0.1
        let short = try await recordTest()
        XCTAssertNil(trial.result)
        controller.finishFromApp()
        XCTAssertFalse(FileManager.default.fileExists(atPath: short.url.path))
        XCTAssertNil(trial.result)
        audio.nextCaptureDuration = 1.5
        await recognizer.setCannedOutput("  ")
        _ = try await recordTest()
        controller.finishFromApp()
        try await waitForController { self.controller.phase == .ready }
        XCTAssertNil(trial.result)
        await recognizer.failNext(with: CocoaError(.fileReadCorruptFile))
        let failed = try await recordTest()
        controller.finishFromApp()
        try await waitForController { self.controller.phase != .transcribing }
        guard case .failed = controller.phase else { return XCTFail("Expected a transcription error") }
        XCTAssertNil(trial.result)
        XCTAssertFalse(FileManager.default.fileExists(atPath: failed.url.path))
    }

    func testBackgroundingStopsCaptureAndDiscardsFinishedResults() async throws {
        let capture = try await recordTest()
        controller.appMovedToBackground()
        XCTAssertFalse(capture.isRecording)
        XCTAssertFalse(FileManager.default.fileExists(atPath: capture.url.path))
        XCTAssertNil(controller.activeTest)
        XCTAssertFalse(controller.canTestDictation)
        controller.isInBackground = false
        _ = try await recordTest()
        controller.finishFromApp()
        try await waitForController { self.trial.result != nil }
        controller.appMovedToBackground()
        XCTAssertNil(trial.result)
        XCTAssertNil(controller.activeTest)
    }

    func testLateRecognitionCannotPublishAfterClosingOrCancelAnotherJob() async throws {
        let started = expectation(description: "Test recording reached recognition")
        await recognizer.armSuspension { started.fulfill() }
        let first = try await recordTest()
        controller.finishFromApp()
        await fulfillment(of: [started], timeout: 4)
        controller.closeTest(trial)
        controller.performPrimaryAction()
        try await waitForController { self.controller.isRecording }
        controller.closeTest(trial)
        await recognizer.resumeSuspended(with: "Old result")
        try await waitForController { !FileManager.default.fileExists(atPath: first.url.path) }
        XCTAssertTrue(controller.isRecording)
        XCTAssertNil(trial.result)
        XCTAssertTrue(controller.transcript.isEmpty)
        XCTAssertNil(controller.transcriptStats)
    }

    func testClosingDuringPermissionDoesNotOpenTheMicrophone() async {
        let requested = expectation(description: "Permission requested")
        audio.beforePermission = { [controller, trial] in
            controller?.closeTest(trial)
            requested.fulfill()
        }
        controller.startTest(trial)
        await fulfillment(of: [requested], timeout: 4)
        XCTAssertEqual(controller.phase, .ready)
        XCTAssertNil(controller.activeTest)
        XCTAssertTrue(audio.createdCaptures.isEmpty)
    }

    func testDeniedPermissionStaysInTheSheetAndRetryWorks() async throws {
        audio.permissionGranted = false
        controller.startTest(trial)
        try await waitForController { self.controller.phase != .requestingPermission }
        guard case .failed = controller.phase else { return XCTFail("Expected the microphone error") }
        XCTAssertTrue(audio.createdCaptures.isEmpty)
        XCTAssertNil(trial.result)
        controller.closeTest(trial)
        XCTAssertEqual(controller.phase, .ready)
        audio.permissionGranted = true
        let capture = try await recordTest()
        controller.closeTest(trial)
        XCTAssertFalse(capture.isRecording)
        XCTAssertFalse(FileManager.default.fileExists(atPath: capture.url.path))
    }

    func testOrdinaryCaptureReplacesOpenReplayWithoutLosingItsMicrophone() async throws {
        _ = try await recordTest()
        controller.finishRecording()
        try await waitForController { self.trial.result != nil }
        controller.startRecording(keyboardJobID: "new")
        try await waitForController { self.controller.isRecording }
        controller.closeTest(trial)
        XCTAssertNil(trial.result)
        XCTAssertNil(controller.activeTest)
        XCTAssertEqual(controller.capture.keyboardJobID, "new")
        XCTAssertTrue(controller.isRecording)
    }

    func testMissingAndOversizedClipsCannotBeReplayed() async throws {
        let url = models.root.appending(path: "clip.wav")
        let missing = await DictationTest.readClip(url)
        XCTAssertNil(missing)
        try FileManager.default.createDirectory(at: models.root, withIntermediateDirectories: true)
        try Data(count: 2 * 1024 * 1024 + 1).write(to: url)
        let oversized = await DictationTest.readClip(url)
        XCTAssertNil(oversized)
    }

    func testLocalModelsProduceTestResultsFromSyntheticRussian() async throws {
        guard let path = ProcessInfo.processInfo.environment["ZVUKEY_GIGAAM_FIXTURES"] else {
            throw XCTSkip("Set ZVUKEY_GIGAAM_FIXTURES for the on-device dictation test.")
        }
        let directory = URL(fileURLWithPath: path, isDirectory: true)
        let clip = try Data(contentsOf: directory.appending(path: "greeting.wav"))
        for model in GigaAMModel.allCases {
            let engine = GigaAMTranscriber(
                choice: .init(model: model, language: "ru-RU"), files: GigaAMFiles(directory: directory)
            )
            try await engine.prepare { _ in }
            controller.transcriber = engine
            audio.nextCaptureDuration = 4.8
            let capture = try await recordTest()
            try clip.write(to: capture.url)
            controller.finishFromApp()
            try await waitForController { self.controller.phase == .ready }
            let result = try XCTUnwrap(trial.result)
            XCTAssertTrue(result.text.lowercased().contains("привет"))
            XCTAssertEqual(result.stats.modelName, model.name)
            XCTAssertEqual(result.stats.language, "ru-RU")
            XCTAssertEqual(trial.playback, .ready)
            XCTAssertFalse(FileManager.default.fileExists(atPath: capture.url.path))
            controller.closeTest(trial)
            controller.transcriber = recognizer
        }
    }

    private func recordTest() async throws -> FakeAudioCapture {
        controller.startTest(trial)
        try await waitForController { self.controller.isRecording }
        let session = try XCTUnwrap(controller.capture.activeSession)
        XCTAssertFalse(session.allowsAstra)
        XCTAssertNil(session.attempt)
        XCTAssertNil(session.stream)
        XCTAssertFalse(session.copyToPasteboard)
        return try XCTUnwrap(audio.createdCaptures.last)
    }
}

extension DictationTestSessionTests {
    func testSystemStopNeverReturnsHomeOrTestWordsForATrial() async throws {
        controller.transcript = "Previous Home text"
        await recognizer.setCannedOutput("Private test phrase")
        for command in [HexSystemCommand.toggleDictation, .stopDictation] {
            _ = try await recordTest()
            let output = await controller.performSystemCommand(command)
            XCTAssertNil(output)
            XCTAssertEqual(controller.transcript, "Previous Home text")
            XCTAssertEqual(trial.result?.text, "Private test phrase")
            let repeated = await controller.performSystemCommand(.stopDictation)
            XCTAssertNil(repeated)
            controller.closeTest(trial)
        }
        controller.performPrimaryAction()
        try await waitForController { self.controller.isRecording }
        await recognizer.setCannedOutput("Ordinary recording")
        let normal = await controller.performSystemCommand(.stopDictation)
        XCTAssertEqual(normal, "Ordinary recording")
    }

    func testSystemCancelClearsTheTestWithoutTouchingHome() async throws {
        controller.transcript = "Earlier text"
        let capture = try await recordTest()
        let result = await controller.performSystemCommand(.cancelDictation)
        XCTAssertNil(result)
        XCTAssertNil(controller.activeTest)
        XCTAssertNil(trial.result)
        XCTAssertEqual(controller.transcript, "Earlier text")
        XCTAssertFalse(capture.isRecording)
        XCTAssertFalse(FileManager.default.fileExists(atPath: capture.url.path))
    }

    func testHomeKeepsOnlyMatchingStats() async throws {
        controller.performPrimaryAction()
        try await waitForController { self.controller.isRecording }
        let capture = try XCTUnwrap(audio.createdCaptures.last)
        controller.finishFromApp()
        try await waitForController { self.controller.phase == .ready }
        XCTAssertEqual(controller.transcriptStats?.seconds, 1.4)
        XCTAssertEqual(controller.transcriptStats?.modelName, "GigaAM Dev")
        XCTAssertNil(controller.activeTest)
        XCTAssertFalse(FileManager.default.fileExists(atPath: capture.url.path))
        let stats = controller.transcriptStats
        controller.clearTranscript()
        XCTAssertNil(controller.transcriptStats)
        XCTAssertTrue(controller.transcript.isEmpty)
        controller.transcriptStats = stats
        controller.startRecording(keyboardJobID: "keyboard")
        try await waitForController { self.controller.isRecording }
        controller.startTest(trial)
        controller.closeTest(trial)
        XCTAssertNil(controller.activeTest)
        XCTAssertEqual(controller.capture.keyboardJobID, "keyboard")
        controller.finishRecording()
        try await waitForController { self.controller.phase == .ready }
        XCTAssertNil(controller.transcriptStats)
        XCTAssertNotNil(controller.keyboardBridge.snapshot().transcript)
    }
}
