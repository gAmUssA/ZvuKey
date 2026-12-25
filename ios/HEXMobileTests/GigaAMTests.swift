import CryptoKit
import XCTest
@testable import HEX

final class GigaAMTests: XCTestCase {
    @MainActor
    func testDecoderNoticesAreIncludedInTheContainingApp() throws {
        let notice = try XCTUnwrap(AcknowledgementsView.shown.first { $0.title.contains("GigaAM") })
        for credit in ["transcribe.cpp authors", "ggml authors", "Silero Team", "GigaAM Multilingual v2",
                       "GigaAM Dev", "GigaAM v4", "RAD Game Tools", "Christopher Langton"] {
            XCTAssertTrue(notice.body.contains(credit), credit)
        }
        let plugins = try XCTUnwrap(Bundle.main.builtInPlugInsURL)
        let resources = try XCTUnwrap(FileManager.default.enumerator(at: plugins, includingPropertiesForKeys: nil))
        for case let item as URL in resources {
            XCTAssertFalse(item.lastPathComponent.hasPrefix("CTranscribe"))
            XCTAssertFalse(item.lastPathComponent.hasPrefix("GigaAMNotices"))
            XCTAssertNotEqual(item.pathExtension, "gguf")
        }
    }

    func testPinnedModelsHaveIndependentIdentitiesAndSizes() {
        let mixed = GigaAMModel.multilingual
        let dev = GigaAMModel.developer
        XCTAssertEqual(mixed.artifact.bytes, 827_548_800)
        XCTAssertEqual(dev.artifact.bytes, 255_076_352)
        XCTAssertNotEqual(mixed.artifact.variant, dev.artifact.variant)
        XCTAssertNotEqual(mixed.artifact.sha256, dev.artifact.sha256)
        for model in GigaAMModel.allCases {
            XCTAssertEqual(model.artifact.source.scheme, "https")
            XCTAssertEqual(model.artifact.source.host, "huggingface.co")
            XCTAssertEqual(model.artifact.sha256.count, 64)
            XCTAssertTrue(model.hasRoom(availableBytes: 0))
            XCTAssertFalse(model.hasRoom(availableBytes: UInt64(model.artifact.bytes)))
            XCTAssertTrue(model.hasRoom(availableBytes: 2 << 30))
        }
    }

    func testVerificationRejectsCorruptionWithoutPublishing() throws {
        let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let file = folder.appending(path: "test")
        let good = Data(repeating: 42, count: (1 << 20) + 3)
        try good.write(to: file)
        let artifact = GigaAMArtifact(
            source: file, bytes: Int64(good.count),
            sha256: SHA256.hash(data: good).map { String(format: "%02x", $0) }.joined(), variant: "test"
        )
        try artifact.verify(file)
        var corrupted = good
        corrupted[corrupted.count - 1] = 0
        try corrupted.write(to: file)
        XCTAssertThrowsError(try artifact.verify(file))
        try corrupted.dropLast().write(to: file)
        XCTAssertThrowsError(try artifact.verify(file))
        let store = GigaAMFiles(directory: folder)
        XCTAssertThrowsError(try store.install(file, as: .developer))
        XCTAssertFalse(store.contains(.developer))
        try good.write(to: store.file(.developer))
        try good.write(to: store.file(.multilingual))
        try store.remove(.developer)
        XCTAssertTrue(store.contains(.multilingual))
        XCTAssertFalse(store.contains(.developer))
    }

    func testShortContinuousAndPausedSpeech() throws {
        let rate = GigaAMSegments.sampleRate
        let silence = [Float](repeating: 0, count: rate)
        XCTAssertThrowsError(try GigaAMSegments.ranges(in: silence)) {
            XCTAssertTrue(EmptyCapture.endsQuietly($0))
        }
        var bad = silence
        bad[500] = .nan
        XCTAssertThrowsError(try GigaAMSegments.ranges(in: bad)) {
            XCTAssertFalse(EmptyCapture.endsQuietly($0))
        }
        let voice = [Float](repeating: 0.1, count: rate * 13)
        let continuous = voice + voice
        XCTAssertEqual(try GigaAMSegments.ranges(in: continuous), [continuous.indices])
        let short = voice + silence + voice.prefix(rate * 11)
        XCTAssertEqual(try GigaAMSegments.ranges(in: short), [short.indices])
        for quiet in [Float(0), 0.0005] {
            let samples = voice + [Float](repeating: quiet, count: rate) + voice + [0.1]
            let cut = voice.count + rate / 2
            XCTAssertEqual(try GigaAMSegments.ranges(in: samples), [0..<cut, cut..<samples.count])
        }
    }

    @MainActor
    func testAppAndKeyboardChooseTheSameLocalModelAndKeepOtherLanguages() async throws {
        let suite = "GigaAMTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let settings = LanguageSettings(defaults: defaults)
        let bridge = KeyboardBridge(defaults: defaults)
        let keyboard = KeyboardSelfDictation(defaults: defaults)
        settings.keyboardLanguages = [.english, .russian, .russianPhonetic, .russianTranslit]
        settings.supportedDictationLanguages = ["en-US", "de-DE"]
        settings.dictationFollowsKeyboard = true
        settings.currentKeyboardLanguage = .russianPhonetic
        XCTAssertNil(settings.gigaAMChoice())
        XCTAssertNil(settings.keyboardDictationLanguage(osMajorVersion: 26))
        defaults.set("unknown", forKey: "settings.dictation.gigaAM")
        XCTAssertNil(settings.gigaAMChoice())

        for model in GigaAMModel.allCases {
            settings.gigaAMModel = model
            try await checkRussianRouting(model: model, settings: settings, keyboard: keyboard, defaults: defaults)
            keyboard.recordHandedToHex(.gigaAM)
            keyboard.recordOpenedHex()
            XCTAssertNil(keyboard.handedToHex)
            XCTAssertEqual(bridge.defaultWarmDuration(osMajorVersion: 26), .off)
            bridge.warmDuration = .fiveMinutes
            XCTAssertEqual(bridge.warmDuration, .fiveMinutes)
            settings.currentKeyboardLanguage = .english
            XCTAssertEqual(settings.gigaAMChoice()?.language, "en-US")
            settings.dictationLanguage = "de-DE"
            XCTAssertNil(settings.gigaAMChoice())
            XCTAssertNil(keyboard.handoffReason(osMajorVersion: 26))
            settings.dictationLanguage = nil
        }
        settings.gigaAMModel = nil
        XCTAssertEqual(settings.dictationMenuLanguages, ["en-US", "de-DE"])
        XCTAssertNil(settings.gigaAMChoice())
        XCTAssertEqual(bridge.warmDuration, .fiveMinutes)
        XCTAssertFalse(AstraDictation(defaults: defaults).isEnabled)
    }

    @MainActor
    private func checkRussianRouting(
        model: GigaAMModel, settings: LanguageSettings, keyboard: KeyboardSelfDictation, defaults: UserDefaults
    ) async throws {
        for layout in [KeyboardLanguage.russian, .russianPhonetic, .russianTranslit] {
            settings.currentKeyboardLanguage = layout
            let choice = try XCTUnwrap(settings.gigaAMChoice())
            XCTAssertEqual(choice.model, model)
            XCTAssertEqual(choice.language, "ru-RU")
            XCTAssertEqual(settings.keyboardDictationLanguage(), "ru-RU")
            XCTAssertTrue(settings.keyboardLanguageChoices(preferred: ["ru-RU"]).contains("ru-RU"))
            XCTAssertEqual(settings.dictationMenuLanguages, ["en-US", "de-DE", "ru-RU"])
            XCTAssertEqual(settings.supportedDictationLanguages, ["en-US", "de-DE"])
            let transcriber = await DictationController.defaultTranscriber(settings: settings)
            XCTAssertEqual(transcriber.engine, .gigaAM(model))
            XCTAssertTrue(transcriber.engine.keyboardSpeechFollowsApp(keyboardNeedsHex: true))
            XCTAssertFalse(transcriber.engine.isAppleSpeech)
            XCTAssertFalse(transcriber.engine.downloads)
            let engines = EngineSettings.current(
                multilingual: MultilingualParakeetSettings(defaults: defaults),
                cohereNano: CohereNanoSettings(defaults: defaults),
                languages: settings
            )
            XCTAssertEqual(engines.gigaAM, model)
            XCTAssertEqual(keyboard.handoffReason(osMajorVersion: 26, hasMemoryToStart: false), .gigaAM)
        }
    }

    @MainActor
    func testGigaAMHandoffRequiresFullAccessAndAnExplicitOpenWhenCold() {
        let view = KeyboardViewModel()
        view.hasFullAccess = true
        view.isModelInstalled = true
        view.opensHexReason = .gigaAM
        XCTAssertEqual(view.route, .opensHex(.gigaAM))
        let block = KeyboardDictationBlock.resolve(route: view.route, language: "ru-RU", osMajorVersion: 26)
        XCTAssertEqual(block, .gigaAM)
        XCTAssertNil(KeyboardDictationBlock.resolve(route: view.route, language: "ru-RU", osMajorVersion: 18))
        var opened: [URL] = []
        view.onOpenURL = { opened.append($0) }
        view.showDictationBlock(.gigaAM)
        XCTAssertTrue(opened.isEmpty)
        view.openHexForDictationBlock()
        XCTAssertEqual(opened, [view.coldStartURL])
        XCTAssertEqual(DictationRoute.resolve(
            hasFullAccess: true, isModelInstalled: true, isWarmAvailable: true,
            localAvailable: false, opensHexReason: .gigaAM
        ), .warm)
        view.hasFullAccess = false
        XCTAssertEqual(view.route, .setUp)
    }

    func testMissingModelAndCancelledRecognitionReturnNoText() async throws {
        let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        let files = GigaAMFiles(directory: folder)
        let transcriber = GigaAMTranscriber(choice: .init(model: .developer, language: "ru-RU"), files: files)
        do {
            try await transcriber.prepare { _ in }
            XCTFail("A missing model cannot prepare")
        } catch {
            XCTAssertEqual(error as? GigaAMError, .integrity)
        }
        let cancelled = Task {
            withUnsafeCurrentTask { $0?.cancel() }
            return try await transcriber.transcribe(folder.appending(path: "missing.wav"))
        }
        do {
            _ = try await cancelled.value
            XCTFail("A cancelled request cannot publish")
        } catch {
            XCTAssertTrue(error is CancellationError)
        }
    }

    func testExplicitDownloadAndRemoval() async throws {
        guard ProcessInfo.processInfo.environment["ZVUKEY_TEST_DOWNLOAD"] == "1" else {
            throw XCTSkip("Opt in to a 255 MB download with ZVUKEY_TEST_DOWNLOAD=1.")
        }
        let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: folder) }
        let files = GigaAMFiles(directory: folder)
        let installer = GigaAMInstaller(files: files)
        try await installer.download(.developer, cellular: false) { _ in }
        XCTAssertTrue(files.contains(.developer))
        XCTAssertFalse(files.contains(.multilingual))
        try GigaAMModel.developer.artifact.verify(files.file(.developer))
        XCTAssertTrue(try folder.resourceValues(forKeys: [.isExcludedFromBackupKey]).isExcludedFromBackup == true)
        try files.remove(.developer)
        XCTAssertFalse(files.contains(.developer))
    }

    func testRecognizesSyntheticRussianOnDevice() async throws {
        guard let path = ProcessInfo.processInfo.environment["ZVUKEY_GIGAAM_FIXTURES"] else {
            throw XCTSkip("Set ZVUKEY_GIGAAM_FIXTURES to the local model and synthetic speech folder.")
        }
        let directory = URL(fileURLWithPath: path, isDirectory: true)
        let files = GigaAMFiles(directory: directory)
        for model in GigaAMModel.allCases {
            let recognizer = GigaAMTranscriber(choice: .init(model: model, language: "ru-RU"), files: files)
            try await recognizer.prepare { _ in }
            let greeting = try await recognizer.transcribe(directory.appending(path: "greeting.wav"))
            XCTAssertTrue(greeting.lowercased().contains("привет"))
            XCTAssertTrue(greeting.lowercased().contains("русск"))
            let mixed = try await recognizer.transcribe(directory.appending(path: "mixed.wav"))
            XCTAssertTrue(mixed.lowercased().contains("github"))
            if model == .multilingual {
                XCTAssertTrue(mixed.lowercased().contains("docker"))
                XCTAssertTrue(mixed.lowercased().contains("логи на"))
            }
            XCTAssertTrue(mixed.lowercased().contains("открой"))
            XCTAssertTrue(mixed.lowercased().contains("сервер"))

            let repeated = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString + ".wav")
            defer { try? FileManager.default.removeItem(at: repeated) }
            let writer = try KeyboardPCMFile(url: repeated, inputSampleRate: 16_000)
            let speech = try StreamingAudioResampler.loadMono16kHz(from: directory.appending(path: "greeting.wav"))
            let pcm = speech.map { Int16(clamping: Int($0 * 32767)).littleEndian }.withUnsafeBytes { Data($0) }
            for _ in 0..<6 {
                writer.append(pcm)
                writer.append(Data(count: 16_000))
            }
            XCTAssertGreaterThan(try writer.finish(), Int64(GigaAMSegments.window))
            let long = try await recognizer.transcribe(repeated).lowercased()
            XCTAssertEqual(long.components(separatedBy: "привет").count - 1, 6)
            XCTAssertEqual(long.components(separatedBy: "телефон").count - 1, 6)
        }
    }
}
