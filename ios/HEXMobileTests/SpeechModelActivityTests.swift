@testable import HEX
import os
import XCTest

/// What Settings says while a speech model gets ready, and when another one can be picked.
@MainActor
final class SpeechModelActivityTests: XCTestCase {
    private var suiteName = ""
    private var defaults: UserDefaults!
    private var models: IsolatedSpeechModels!
    private var languages: LanguageSettings!

    override func setUp() async throws {
        suiteName = "hex.tests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        models = IsolatedSpeechModels(defaults: defaults)
        languages = LanguageSettings(defaults: defaults)
        languages.dictationLanguage = "ru-RU"
    }

    override func tearDown() async throws {
        models = nil
        languages = nil
        defaults.removePersistentDomain(forName: suiteName)
    }

    func testEveryWaitHasItsOwnExplanation() {
        let waits: [(shown: SpeechModelActivity, expected: SpeechModelActivity)] = [
            (resolve(.requestingPermission), .permission),
            (resolve(.recording), .recording),
            (resolve(.transcribing), .transcribing),
            (resolve(.ready, verifying: true), .verifyingCopy)
        ]
        for (activity, expected) in waits {
            XCTAssertEqual(activity, expected)
            XCTAssertFalse(activity.allowsSelection, activity.title)
            XCTAssertFalse(activity.allowsRemoval, activity.title)
            XCTAssertTrue(activity.isWorking)
        }
        let rest: [SpeechModelActivity] = [
            .preparing(model: "GigaAM Dev", step: "", fraction: nil), .needed, .failed("No")
        ]
        let all = waits.map(\.expected) + rest
        XCTAssertEqual(Set(all.map(\.title)).count, all.count)
        // The recording is what has to end first, whatever else is under way.
        XCTAssertEqual(resolve(.recording, verifying: true), .recording)
    }

    func testAPreparationNamesItsModelAndOnlyShowsAShareItWasGiven() {
        let unknown = resolve(.preparingModel, preparing: "Parakeet Ultra", fraction: 0)
        XCTAssertEqual(unknown, .preparing(model: "Parakeet Ultra", step: "Step", fraction: nil))
        XCTAssertTrue(unknown.title.contains("Parakeet Ultra"))
        XCTAssertTrue(unknown.allowsSelection, "the controller replaces a load safely")
        XCTAssertFalse(unknown.allowsRemoval, "the load may still read the files")
        XCTAssertEqual(
            resolve(.preparingModel, preparing: "GigaAM Dev", fraction: 0.8),
            .preparing(model: "GigaAM Dev", step: "Step", fraction: 0.8)
        )
        let unpicked = resolve(.preparingModel, preparing: nil, fraction: 0)
        XCTAssertFalse(unpicked.title.isEmpty)
        XCTAssertNotEqual(unpicked.title, unknown.title)
    }

    func testProgressDoesNotRepeatTheAnnouncement() {
        let early = resolve(.preparingModel, preparing: "GigaAM Dev", fraction: 0.1)
        let late = resolve(.preparingModel, preparing: "GigaAM Dev", fraction: 0.8)
        XCTAssertNotEqual(early, late)
        XCTAssertEqual(early.announcement, late.announcement)
        XCTAssertNotEqual(late.announcement, resolve(.ready).announcement)
    }

    func testOnlyAModelFailureIsShownAsOne() {
        let failed = resolve(.failed("Try again"), modelFailed: true)
        XCTAssertEqual(failed, .failed("Try again"))
        XCTAssertTrue(failed.allowsSelection)
        XCTAssertTrue(failed.allowsRemoval)
        XCTAssertEqual(resolve(.failed("No microphone")), .ready("Apple Speech"))
    }

    func testTheNewCopyIsTranslated() throws {
        let path = try XCTUnwrap(Bundle.main.path(forResource: "ru", ofType: "lproj"))
        let russian = try XCTUnwrap(Bundle(path: path))
        for key in [
            "Preparing %@", "Preparing the standard speech model", "Waiting for microphone access",
            "Recording in progress", "Transcribing your recording", "The speech model didn’t load",
            "Verifying the keyboard’s copy of GigaAM Dev", "Ready to dictate in the app", "%@ is ready",
            "You can choose another installed model while this one gets ready.",
            "Finish or cancel the recording to change models.", "You can change models when this finishes."
        ] {
            XCTAssertNotEqual(russian.localizedString(forKey: key, value: key, table: nil), key, key)
        }
    }

    func testDevToStandardAndBackWhileStandardStillPrepares() async throws {
        let folder = models.root.appending(path: "GigaAM")
        let files = GigaAMFiles(directory: folder)
        let keyboard = GigaAMFiles(directory: folder.appending(path: "KeyboardDev"))
        for store in [files, keyboard] {
            try FileManager.default.createDirectory(at: store.directory, withIntermediateDirectories: true)
            try Data([1]).write(to: store.file(.developer))
        }
        languages.gigaAMModel = .developer
        languages.keyboardDevEnabled = true
        let downloads = GigaAMDownloads(files: files, keyboard: keyboard, settings: languages)
        let standard = GatedEngine(engine: .appleSpeech, waits: true)
        let controller = makeController(standard: standard)

        controller.prepareModel()
        try await waitUntil { controller.phase == .ready }
        XCTAssertEqual(controller.speechModelActivity(), .ready("GigaAM Dev"))

        controller.selectGigaAM(nil)
        XCTAssertNil(controller.selectedGigaAM)
        try await waitUntil { controller.preparingEngine == .appleSpeech }
        let waiting = controller.speechModelActivity()
        XCTAssertEqual(waiting.title, SpeechModelActivity.preparing(
            model: DictationEngine.appleSpeech.displayName, step: "", fraction: nil
        ).title)
        XCTAssertTrue(waiting.allowsSelection)

        controller.selectGigaAM(.developer)
        try await waitUntil { controller.phase == .ready }
        XCTAssertEqual(controller.engine, .gigaAM(.developer))
        XCTAssertEqual(languages.gigaAMModel, .developer)

        // The replaced load ends late and changes nothing.
        standard.open()
        try await Task.sleep(for: .milliseconds(50))
        XCTAssertEqual(controller.engine, .gigaAM(.developer))
        XCTAssertEqual(controller.speechModelActivity(), .ready("GigaAM Dev"))

        downloads.refresh()
        XCTAssertNil(downloads.downloading)
        XCTAssertEqual(downloads.installed, [.developer])
        XCTAssertTrue(downloads.keyboardDevEnabled)
        XCTAssertTrue(keyboard.contains(.developer))
        XCTAssertEqual(models.ultraTransfers, 0)
        XCTAssertEqual(models.keyboardDownloads, 0)
    }

    func testAFailedStandardLoadExplainsItselfAndDevStillComesBack() async throws {
        let standard = GatedEngine(engine: .appleSpeech, waits: false, error: CocoaError(.fileReadCorruptFile))
        let controller = makeController(standard: standard)
        languages.gigaAMModel = nil
        controller.prepareModel()
        try await waitUntil { if case .failed = controller.phase { true } else { false } }
        guard case let .failed(message) = controller.speechModelActivity() else {
            return XCTFail("\(controller.speechModelActivity())")
        }
        XCTAssertFalse(message.isEmpty)

        controller.selectGigaAM(.developer)
        try await waitUntil { controller.phase == .ready }
        XCTAssertEqual(controller.speechModelActivity(), .ready("GigaAM Dev"))
    }

    private func resolve(
        _ phase: DictationController.Phase, modelFailed: Bool = false, preparing: String? = nil,
        fraction: Double = 0, verifying: Bool = false
    ) -> SpeechModelActivity {
        .resolve(
            phase: phase, active: "Apple Speech", modelFailed: modelFailed, preparing: preparing,
            progress: ModelPreparationProgress(fractionCompleted: fraction, detail: "Step"), verifyingCopy: verifying
        )
    }

    private func makeController(standard: GatedEngine) -> DictationController {
        DictationController(
            keyboardBridge: KeyboardBridge(defaults: defaults),
            transcriberFactory: { [languages] in
                guard let choice = languages?.gigaAMChoice() else { return standard }
                return GatedEngine(engine: .gigaAM(choice.model), waits: false)
            },
            autoPrepareOnInit: false,
            languageSettings: languages,
            models: models.environment
        )
    }

    private func waitUntil(_ condition: () -> Bool) async throws {
        for _ in 0 ..< 400 {
            if condition() { return }
            try await Task.sleep(for: .milliseconds(10))
        }
        XCTFail("the controller did not reach the expected state")
    }
}

/// An engine whose load can be held open past its cancellation, as Core ML's can.
private actor GatedEngine: LocalTranscribing {
    nonisolated let engine: DictationEngine
    let languageName = "Russian"
    let languageIdentifier = "ru-RU"
    private let error: Error?
    private let closed: OSAllocatedUnfairLock<Bool>

    init(engine: DictationEngine, waits: Bool, error: Error? = nil) {
        self.engine = engine
        self.error = error
        closed = OSAllocatedUnfairLock(initialState: waits)
    }

    nonisolated func open() { closed.withLock { $0 = false } }

    func prepare(progressHandler: @escaping @Sendable (ModelPreparationProgress) -> Void) async throws {
        while closed.withLock({ $0 }) { try? await Task.sleep(for: .milliseconds(2)); await Task.yield() }
        if let error { throw error }
        progressHandler(ModelPreparationProgress(fractionCompleted: 1, detail: "Ready"))
    }

    func transcribe(_: URL) async throws -> String { "" }
}
