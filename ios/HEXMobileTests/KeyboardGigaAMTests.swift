import XCTest
@testable import HEX

final class KeyboardGigaAMTests: XCTestCase {
    @MainActor
    func testDevNeedsExplicitOptInFilesAndCaptureButNoAppleAsset() throws {
        let name = "KeyboardDev.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        let settings = LanguageSettings(defaults: defaults)
        settings.supportedDictationLanguages = ["en-US"]
        settings.keyboardLanguages = [.english, .russian]
        settings.dictationFollowsKeyboard = true
        settings.currentKeyboardLanguage = .russian
        settings.gigaAMModel = .developer
        let keyboard = KeyboardSelfDictation(defaults: defaults)
        XCTAssertFalse(settings.keyboardDevEnabled)
        defaults.set("not-a-copy", forKey: "settings.dictation.gigaAM.keyboardDev")
        XCTAssertFalse(settings.keyboardDevEnabled)
        XCTAssertEqual(keyboard.handoffReason(osMajorVersion: 26, devReady: true), .gigaAM)
        settings.keyboardDevEnabled = true
        XCTAssertEqual(keyboard.handoffReason(osMajorVersion: 18, devReady: true), .gigaAM)
        XCTAssertEqual(keyboard.handoffReason(osMajorVersion: 26, devReady: false), .gigaAM)
        XCTAssertNil(keyboard.handoffReason(osMajorVersion: 26, devReady: true))
        XCTAssertEqual(keyboard.handoffReason(osMajorVersion: 26, hasMemoryToStart: false, devReady: true), .memory)
        let needed = KeyboardDevBudget.start
        XCTAssertEqual(keyboard.handoffReason(osMajorVersion: 26, devReady: true, devHeadroom: needed - 1), .memory)
        XCTAssertNil(keyboard.handoffReason(osMajorVersion: 26, devReady: true, devHeadroom: needed))
        keyboard.recordHandedToHex(.memory)
        XCTAssertNil(keyboard.handedToHex)
        let lowMemory = String(localized: "Not enough memory to dictate here")
        XCTAssertEqual(GigaAMError.insufficientMemory.keyboardHint, lowMemory)
        XCTAssertNotNil(GigaAMError.integrity.keyboardHint)
        XCTAssertNil(GigaAMError.noSpeech.keyboardHint)
        XCTAssertEqual(KeyboardBridge(defaults: defaults).warmDuration, .off)
        KeyboardCaptureAvailability(defaults: defaults).record(.init(hasGetUserMedia: false, hasAudioContext: true))
        XCTAssertEqual(keyboard.handoffReason(osMajorVersion: 27, devReady: true), .webCapture)
        KeyboardCaptureAvailability(defaults: defaults).record(KeyboardWebCaptureCapability(hasGetUserMedia: true, hasAudioContext: true))
        settings.currentKeyboardLanguage = .english
        XCTAssertNil(keyboard.handoffReason(osMajorVersion: 27, devReady: true))
        settings.gigaAMModel = .multilingual
        XCTAssertEqual(keyboard.handoffReason(osMajorVersion: 27, devReady: true), .gigaAM)
    }

    func testNoDecoderForMissingFileBadChecksumOrLowMemory() async throws {
        let root = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: root) }
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        let local = GigaAMFiles(directory: root)
        let shared = GigaAMFiles(directory: root.appending(path: "shared"))
        let name = "DevFailure.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: name))
        let settings = LanguageSettings(defaults: defaults)
        settings.keyboardDevEnabled = true
        let firstCopy = try XCTUnwrap(settings.keyboardDevCopy)
        let decoder = KeyboardGigaAM(guardName: name) {
            LanguageSettings(defaults: UserDefaults(suiteName: name)).keyboardDevCopy
        }
        defer {
            ParakeetLoadGuard(model: name).forget()
            defaults.removePersistentDomain(forName: name)
        }
        XCTAssertFalse(decoder.canStart(files: nil))
        XCTAssertFalse(decoder.canStart(files: shared))
        try Data("bad".utf8).write(to: local.file(.developer))
        try FileManager.default.createDirectory(at: shared.directory, withIntermediateDirectories: true)
        try Data("stale".utf8).write(to: shared.file(.developer).appendingPathExtension("partial"))
        XCTAssertThrowsError(try shared.publishDeveloper(from: local))
        XCTAssertFalse(shared.contains(.developer))
        XCTAssertEqual(try FileManager.default.contentsOfDirectory(atPath: shared.directory.path), [])
        do {
            _ = try await decoder.transcribe(root, files: local, available: { 0 })
            XCTFail("Low memory must stop work before opening the file")
        } catch GigaAMError.insufficientMemory {}
        // A same-sized file passes the cheap preflight. The memory failure
        // must still keep the keyboard in the app until the next copy.
        let sparse = try FileHandle(forWritingTo: local.file(.developer))
        try sparse.truncate(atOffset: UInt64(GigaAMModel.developer.artifact.bytes))
        try sparse.close()
        XCTAssertFalse(decoder.canStart(files: local))
        settings.keyboardDevEnabled = false
        XCTAssertNil(settings.keyboardDevCopy)
        settings.keyboardDevEnabled = true
        XCTAssertNotEqual(settings.keyboardDevCopy, firstCopy)
        XCTAssertTrue(decoder.canStart(files: local))
        do {
            _ = try await decoder.transcribe(root, files: local)
            XCTFail("A corrupt copy must never reach the decoder")
        } catch GigaAMError.integrity {}
        XCTAssertFalse(decoder.canStart(files: local))
    }

    func testInterruptedDevJobKeepsLanguageAndLegacyJobsRemainReadable() throws {
        let defaultsName = "KeyboardInterruptedDev.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: defaultsName))
        defer { defaults.removePersistentDomain(forName: defaultsName) }
        var record = KeyboardInterruptedRecording(
            jobID: "dev", fileName: "dev-test.wav", document: nil, seconds: 4, cutShort: false, at: 1
        )
        record.save(defaults: defaults)
        XCTAssertEqual(KeyboardInterruptedRecording.load(defaults: defaults), record)
        record.devLanguage = "ru-RU"
        record.save(defaults: defaults)
        XCTAssertEqual(KeyboardInterruptedRecording.load(defaults: defaults)?.devLanguage, "ru-RU")
    }

    @MainActor
    func testSettingsOnlyEnableACompleteCopyAndClearBothCopiesOnRemoval() async throws {
        guard let path = ProcessInfo.processInfo.environment["ZVUKEY_GIGAAM_FIXTURES"] else {
            throw XCTSkip("Set ZVUKEY_GIGAAM_FIXTURES for real Dev installation.")
        }
        let root = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        let suite = "DevOptIn.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer {
            try? FileManager.default.removeItem(at: root)
            defaults.removePersistentDomain(forName: suite)
        }
        let local = GigaAMFiles(directory: root)
        let shared = GigaAMFiles(directory: root.appending(path: "shared"))
        let settings = LanguageSettings(defaults: defaults)
        let store = GigaAMDownloads(files: local, keyboard: shared, settings: settings)
        XCTAssertFalse(store.keyboardDevEnabled)
        await store.setKeyboardDev(true)
        XCTAssertFalse(settings.keyboardDevEnabled)
        XCTAssertNotNil(store.errorMessage)
        let fixture = GigaAMFiles(directory: URL(fileURLWithPath: path, isDirectory: true))
        try FileManager.default.copyItem(at: fixture.file(.developer), to: local.file(.developer))
        store.refresh()
        XCTAssertTrue(store.installed.contains(.developer))
        XCTAssertFalse(shared.contains(.developer))
        await store.setKeyboardDev(true)
        XCTAssertTrue(settings.keyboardDevEnabled)
        XCTAssertNil(store.errorMessage)
        XCTAssertTrue(store.keyboardDevEnabled)
        let resource = try shared.directory.resourceValues(forKeys: [.isExcludedFromBackupKey])
        XCTAssertTrue(resource.isExcludedFromBackup == true)
        await store.setKeyboardDev(false)
        XCTAssertFalse(settings.keyboardDevEnabled)
        XCTAssertFalse(shared.contains(.developer))
        XCTAssertTrue(local.contains(.developer))
        await store.setKeyboardDev(true)
        store.remove(.developer)
        XCTAssertFalse(settings.keyboardDevEnabled)
        XCTAssertFalse(local.contains(.developer))
        XCTAssertFalse(shared.contains(.developer))
    }

    func testWindowsStayBoundedAndConsumeEveryFrameOnce() throws {
        let rate = GigaAMSegments.sampleRate
        for count in [rate, 8 * rate, 8 * rate + 1, 23 * rate + 3, 35 * rate] {
            let samples = (0..<count).map { Int16(($0 % 12_000) + 1) }
            let url = try recording(samples)
            defer { try? FileManager.default.removeItem(at: url) }
            var lengths = [Int]()
            var offset = 0
            let text = try KeyboardDevAudio.transcribe(url) { segment in
                XCTAssertLessThanOrEqual(segment.count, KeyboardDevBudget.window)
                XCTAssertGreaterThanOrEqual(segment.count, 4_800)
                XCTAssertEqual(segment.first, Float(samples[offset]) / 32_768)
                offset += segment.count
                lengths.append(segment.count)
                return "да"
            }
            XCTAssertEqual(offset, count)
            XCTAssertEqual(text, Array(repeating: "да", count: lengths.count).joined(separator: " "))
        }
    }

    func testPauseBoundaryAndNoPartialResult() throws {
        let rate = GigaAMSegments.sampleRate
        var samples = [Int16](repeating: 800, count: 10 * rate)
        samples.replaceSubrange(5 * rate..<6 * rate, with: repeatElement(0, count: rate))
        let url = try recording(samples)
        defer { try? FileManager.default.removeItem(at: url) }
        var count = 0
        XCTAssertThrowsError(try KeyboardDevAudio.transcribe(url) { segment in
            count += 1
            if count == 1 {
                XCTAssertEqual(segment.count, 88_000)
                return "первая часть"
            }
            return ""
        }) { XCTAssertEqual($0 as? GigaAMError, .decode) }
        XCTAssertEqual(count, 2)
        let quiet = try recording([Int16](repeating: 0, count: rate))
        defer { try? FileManager.default.removeItem(at: quiet) }
        XCTAssertThrowsError(try KeyboardDevAudio.transcribe(quiet) { _ in
            XCTFail("The decoder must skip silence")
            return ""
        }) {
            XCTAssertEqual($0 as? GigaAMError, .noSpeech)
        }
    }
}

extension KeyboardGigaAMTests {
    func testLongEmptyRecordingDoesNotOfferAShortRetry() throws {
        let phrase = [Int16](repeating: 800, count: GigaAMSegments.sampleRate / 4)
        let silence = [Int16](repeating: 0, count: GigaAMSegments.window)
        let url = try recording(silence + phrase)
        defer { try? FileManager.default.removeItem(at: url) }
        for decode in [KeyboardDevAudio.transcribe, GigaAMRecording.transcribe] {
            var calls = 0
            XCTAssertThrowsError(try decode(url) { _ in
                calls += 1
                return ""
            }) { XCTAssertEqual($0 as? GigaAMError, .noSpeech) }
            XCTAssertEqual(calls, 1)
        }
    }

    func testOnlySustainedAudibleEmptyDecodesCanOfferANewRecording() throws {
        let rate = GigaAMSegments.sampleRate
        let silence = [Int16](repeating: 0, count: rate)
        let syllable = [Int16](repeating: 800, count: rate / 5)
        let activity = syllable + silence
        let tap = [Int16](repeating: 900, count: rate / 25)
        let hum = [Int16](repeating: 780, count: rate)
        let noise = [Int16](repeating: 12, count: rate)
        for (pcm, expected) in [
            (activity, GigaAMError.audibleEmpty), (tap + silence, .noSpeech), (syllable, .noSpeech),
            (hum, .noSpeech), (noise + silence, .noSpeech), (tap + silence + tap, .noSpeech)
        ] {
            let url = try recording(pcm)
            defer { try? FileManager.default.removeItem(at: url) }
            XCTAssertThrowsError(try KeyboardDevAudio.transcribe(url) { _ in "" }) {
                XCTAssertEqual($0 as? GigaAMError, expected)
                XCTAssertTrue(EmptyCapture.endsQuietly($0))
            }
            XCTAssertThrowsError(try GigaAMRecording.transcribe(url) { _ in "" }) {
                XCTAssertEqual($0 as? GigaAMError, expected)
            }
        }
        let url = try recording(activity)
        defer { try? FileManager.default.removeItem(at: url) }
        XCTAssertEqual(try KeyboardDevAudio.transcribe(url) { _ in "да" }, "да")
        XCTAssertThrowsError(try KeyboardDevAudio.transcribe(url) { _ in throw CancellationError() }) {
            XCTAssertTrue($0 is CancellationError)
        }
        XCTAssertEqual(GigaAMSegments.emptyResult(in: [Float](repeating: .nan, count: rate)[...]), .decode)
    }

    private func recording(_ speech: [Int16]) throws -> URL {
        let url = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString + ".wav")
        let writer = try KeyboardPCMFile(url: url, inputSampleRate: 16_000)
        writer.append(speech.withUnsafeBytes { Data($0) })
        XCTAssertEqual(try writer.finish(), Int64(speech.count))
        return url
    }

    func testRealDevCopyAndDecodeShortMixedAndLongRussian() async throws {
        guard let path = ProcessInfo.processInfo.environment["ZVUKEY_GIGAAM_FIXTURES"] else {
            throw XCTSkip("Set ZVUKEY_GIGAAM_FIXTURES for real Dev dictation.")
        }
        let folder = URL(fileURLWithPath: path, isDirectory: true)
        let local = GigaAMFiles(directory: folder)
        let shared = GigaAMFiles(directory: FileManager.default.temporaryDirectory.appending(path: UUID().uuidString))
        defer { try? FileManager.default.removeItem(at: shared.directory) }
        try shared.publishDeveloper(from: local)
        XCTAssertFalse(shared.contains(.multilingual))
        let name = "DevDecoder.\(UUID().uuidString)"
        let decoder = KeyboardGigaAM(guardName: name)
        defer { ParakeetLoadGuard(model: name).forget() }
        XCTAssertTrue(decoder.canStart(available: KeyboardDevBudget.start, files: shared))
        XCTAssertFalse(decoder.canStart(available: KeyboardDevBudget.start - 1, files: shared))
        let mixed = folder.appending(path: "mixed.wav")
        let text = try await decoder.transcribe(mixed, files: shared).lowercased()
        for word in ["открой", "github", "сервер"] { XCTAssertTrue(text.contains(word), word) }
        let greeting = try StreamingAudioResampler.loadMono16kHz(from: folder.appending(path: "greeting.wav"))
        let speech = greeting.map { Int16(clamping: Int($0 * 32_767)) } + [Int16](repeating: 0, count: 8_000)
        let long = try recording(Array(repeating: speech, count: 6).flatMap { $0 })
        defer { try? FileManager.default.removeItem(at: long) }
        let repeated = try await decoder.transcribe(long, files: shared).lowercased()
        for word in ["привет", "телефон"] { XCTAssertEqual(repeated.components(separatedBy: word).count - 1, 6) }
        let cancelled = Task { try await decoder.transcribe(long, files: shared) }
        cancelled.cancel()
        do {
            _ = try await cancelled.value
            XCTFail("Cancelled jobs must not insert any text")
        } catch is CancellationError {}
        XCTAssertTrue(decoder.canStart(files: shared))
        let file = try FileHandle(forWritingTo: shared.file(.developer))
        try file.write(contentsOf: Data([0]))
        try file.close()
        do {
            _ = try await decoder.transcribe(mixed, files: shared)
            XCTFail("A corrupt copy must fail verification before mapping")
        } catch GigaAMError.integrity {}
        XCTAssertFalse(decoder.canStart(files: shared))
        try shared.remove(.developer)
        XCTAssertFalse(decoder.canStart(files: shared))
        try GigaAMModel.developer.artifact.verify(local.file(.developer))
    }
}
