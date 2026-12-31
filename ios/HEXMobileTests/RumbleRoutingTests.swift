import Foundation
@testable import HEX
import Testing
import UIKit

@MainActor
struct RumbleRoutingTests {
    private let russian = KeyboardPackChoice(model: .rumble, language: .russian)

    @Test func missingOrUnknownSettingsStayOff() throws {
        let suite = UUID().uuidString
        let store = try #require(UserDefaults(suiteName: suite))
        defer { store.removePersistentDomain(forName: suite) }
        let rumble = KeyboardPackSettings(.rumble, defaults: store)
        #expect(KeyboardPackChoice.preferred(defaults: store) == nil)
        #expect(KeyboardPackSettings(.rumble, defaults: nil).active(hasFiles: true) == nil)
        for invalid: [String: String] in [
            [:], ["schema_version": "2", "language": "en"], ["language": "ru"],
            ["schema_version": "1", "language": "uk"], ["schema_version": "1", "language": "auto"]
        ] {
            store.set(invalid, forKey: KeyboardPack.rumble.key)
            #expect(rumble.language == nil)
        }
    }

    @Test func selectionsAreExclusiveAndSeparateFromTheUsualModel() throws {
        let suite = UUID().uuidString
        let store = try #require(UserDefaults(suiteName: suite))
        defer { store.removePersistentDomain(forName: suite) }
        let tiny = KeyboardPackSettings(.tinyASR, defaults: store)
        let rumble = KeyboardPackSettings(.rumble, defaults: store)
        let usual = LanguageSettings(defaults: store)
        usual.gigaAMModel = .developer
        usual.dictationLanguage = "en-US"
        tiny.language = .ukrainian
        rumble.language = .ukrainian
        #expect(tiny.language == .ukrainian)
        #expect(rumble.language == nil)
        rumble.language = .russian
        #expect(tiny.language == nil)
        #expect(rumble.language == .russian)
        #expect(rumble.active(hasFiles: false) == nil)
        if #available(iOS 26.0, *) {
            #expect(KeyboardPackChoice.preferred(defaults: store) == russian)
            rumble.switchLanguage(to: "uk-UA")
            #expect(rumble.language == .russian)
            rumble.switchLanguage(to: "en-US")
            #expect(rumble.active(hasFiles: true) == .english)
            usual.setEnglishOnly(true)
            #expect(KeyboardPackChoice.preferred(defaults: store) == nil)
            usual.setEnglishOnly(false)
            store.set("en", forKey: KeyboardPack.tinyASR.key)
            #expect(KeyboardPackChoice.preferred(defaults: store) == nil)
            tiny.language = nil
            rumble.loadGuard.setAside()
            #expect(rumble.active(hasFiles: true) == nil)
            #expect(!tiny.loadGuard.lastLoadWasInterrupted)
            rumble.loadGuard.forget()
            #expect(rumble.active(hasFiles: true) == .english)
        } else {
            #expect(rumble.active(hasFiles: true) == nil)
        }
        tiny.language = .english
        rumble.language = nil
        #expect(tiny.language == .english)
        #expect(store.object(forKey: KeyboardPack.rumble.key) == nil)
        #expect(usual.gigaAMModel == .developer)
        #expect(usual.dictationLanguage == "en-US")
    }

    @Test func activeSessionAndEnglishOnceKeepTheirRoutes() {
        var state = KeyboardSpeechRoute.State(pack: russian, gigaAM: .multilingual, needsApp: true)
        #expect(state.active(warm: true) == .warmSession)
        #expect(state.active(warm: false) == .inKeyboard("Rumble 2 Flash · Русский"))
        #expect(state.preview(for: .multilingual) == .opensApp)
        state.captureUnavailable = true
        #expect(state.active(warm: false) == .opensApp)
        let routing = KeyboardSelfDictation(defaults: nil)
        #expect(routing.handoffReason(osMajorVersion: 26, packReady: true) == nil)
        #expect(routing.handoffReason(osMajorVersion: 26, hasMemoryToStart: false, packReady: true) == .memory)
        let single = routing.handoffReason(osMajorVersion: 26, englishOnce: true, packReady: true)
        #expect(single == routing.handoffReason(osMajorVersion: 26, englishOnce: true))
    }

    @Test func waveformMenuCanSwitchPacksWithoutKeepingUkrainian() throws {
        let menu = HexStyleMenuView(frame: CGRect(x: 0, y: 0, width: 320, height: 216))
        menu.anchor = CGRect(x: 8, y: 4, width: 45, height: 42)
        menu.speechPack = .tinyASR
        menu.dictationLanguage = "ru-RU"
        menu.show(page: .languages)
        menu.speechPack = .rumble
        menu.layoutIfNeeded()
        let panel = try #require(menu.subviews.first)
        let rows = panel.subviews.compactMap { $0 as? UIControl }
        #expect(rows.compactMap(\.accessibilityLabel) == ["Русский", "English"])
        #expect(rows.first?.accessibilityTraits.contains(.selected) == true)
        var selected: String?
        menu.onLanguage = { selected = $0 }
        rows.last?.sendActions(for: .touchUpInside)
        #expect(selected == "en-US")
    }

    @Test func recordingIsBoundToOneRegularFieldAndOneModel() throws {
        let appearance = UUID()
        let document = UUID()
        func field(_ identifier: UUID?, secure: Bool = false, access: Bool = true) -> AstraField {
            AstraField(
                appearance: appearance, document: identifier, visible: true, fullAccess: access,
                secure: secure, content: nil, keyboard: .default, lab: AstraDictation(defaults: nil, relay: nil)
            )
        }
        let folder = FileManager.default.temporaryDirectory
        let pack = RumblePack(root: folder)
        let url = folder.appending(path: UUID().uuidString + ".wav")
        defer { try? FileManager.default.removeItem(at: url) }
        let normal = field(document)
        for blocked in [field(nil), field(document, secure: true), field(document, access: false)] {
            #expect(KeyboardPackRequest(choice: russian, field: blocked, rumble: pack) == nil)
        }
        #expect(KeyboardPackRequest(choice: russian, field: normal, rumble: nil) == nil)
        let invalid = KeyboardPackChoice(model: .rumble, language: .ukrainian)
        #expect(KeyboardPackRequest(choice: invalid, field: normal, rumble: pack) == nil)
        let request = try #require(KeyboardPackRequest(choice: russian, field: normal, rumble: pack))
        #expect(request.matches(field: normal, choice: russian))
        #expect(!request.matches(field: field(UUID()), choice: russian))
        #expect(!request.matches(field: normal, choice: .init(model: .tinyASR, language: .russian)))
        #expect(!request.matches(field: normal, choice: .init(model: .rumble, language: .english)))
        #expect(!request.matches(field: normal, choice: nil))
        let file = try request.openRecording(at: url, sampleRate: 16_000)
        #expect(request.stream == nil)
        #expect(throws: RumbleError.busy) { try request.openRecording(at: url, sampleRate: 16_000) }
        request.memoryWarning()
        #expect(request.availableMemory() == 0)
        request.cancel()
        _ = try file.finish()
    }
}

extension RumbleRoutingTests {
    @Test func buildNineteenOffersRumbleOnceAfterBuildEighteen() throws {
        let suite = UUID().uuidString
        let store = try #require(UserDefaults(suiteName: suite))
        defer { store.removePersistentDomain(forName: suite) }
        let previous = try #require(WhatsNew.release(forAppVersion: "1.0.0", build: 18))
        let current = try #require(WhatsNew.release(forAppVersion: "1.0.0", build: 19))
        #expect(previous.id == "1.0.0+18")
        #expect(current.id == "1.0.0+19")
        #expect(
            current.items.map { String(localized: $0.title) } == [
                String(localized: "Rumble 2 Flash (Experimental)"), String(localized: "Check which model ran"),
                String(localized: "Fewer false replies with GigaAM Dev")
            ])
        WhatsNew.markSeen(previous, defaults: store)
        #expect(WhatsNew.decideAtLaunch(current, defaults: store, firstRun: false) == current)
        WhatsNew.markSeen(current, defaults: store)
        #expect(WhatsNew.decideAtLaunch(current, defaults: store, firstRun: false) == nil)
    }

    @Test func successfulAndFallbackResultsIdentifyOnlyTheModelThatProducedText() async throws {
        let suite = UUID().uuidString
        let store = try #require(UserDefaults(suiteName: suite))
        defer { store.removePersistentDomain(forName: suite) }
        let reports = LocalDictationReports(defaults: store)
        reports.enabled = true
        let field = AstraField(
            appearance: UUID(), document: UUID(), visible: true, fullAccess: true, secure: false,
            content: nil, keyboard: .default, lab: AstraDictation(defaults: store, relay: nil)
        )
        let cases: [(RumbleError?, LocalDictationReport.Fallback?)] = [
            (nil, nil), (.memory, .memory), (.busy, .busy), (.duration, .duration),
            (.integrity, .unavailable), (.load, .loading), (.decode, .failed)
        ]
        for (error, reason) in cases {
            let feedback = try #require(
                KeyboardDictationFeedback(
                    id: UUID().uuidString, field: field, remote: false, reports: reports
                ))
            let start = ContinuousClock.now
            #expect(feedback.stop(in: field, available: 52 << 20, at: start))
            let output = try await KeyboardPackRecognition.finish(
                choice: russian, feedback: feedback,
                recognize: {
                    if let error { throw error }
                    return "Добрый день"
                },
                installed: { locale in
                    #expect(error != nil)
                    #expect(locale == "ru-RU")
                    return ("Вся запись", SpeechLanguage(locale: Locale(identifier: locale), module: .speech))
                }
            )
            let recognizer: DictationRecognizer = error == nil ? .rumble2Flash : .appleSpeech
            #expect(output.recognizer == recognizer)
            #expect(feedback.attempted == recognizer)
            #expect(output.text == (error == nil ? "Добрый день" : "Вся запись"))
            feedback.finish(
                in: field, source: .keyboard, outcome: .recognized, recognizer: output.recognizer,
                at: start + .milliseconds(90)
            )
            #expect(
                reports.latest()
                    == LocalDictationReport(
                        source: .keyboard, outcome: .recognized, recognizer: recognizer,
                        fallback: reason, milliseconds: 90, freeMiB: 52
                    ))
        }
    }

    @Test func aPartialRecordingCannotReachEitherRecognizer() async throws {
        let url = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString + ".wav")
        defer { try? FileManager.default.removeItem(at: url) }
        let writer = try KeyboardPCMFile(url: url, inputSampleRate: 16_000)
        writer.append(Data(repeating: 0, count: 32_000))
        #expect(try writer.finish() == 16_000)
        try await RumbleAudio.validateForRetry(url, frames: 16_000)
        for expected: Int64 in [32_000, 128_001, Int64.max] {
            await #expect(throws: RumbleError.incomplete) {
                try await KeyboardPackRecognition.finish(
                    choice: russian, feedback: nil,
                    recognize: {
                        _ = try RumbleAudio.read(url, frames: expected)
                        Issue.record("Incomplete data reached the decoder")
                        return "partial"
                    },
                    installed: { _ in
                        Issue.record("Never retry a partial recording")
                        return nil
                    })
            }
        }
        let handle = try FileHandle(forWritingTo: url)
        try handle.truncate(atOffset: 8_000)
        try handle.close()
        await #expect(throws: RumbleError.incomplete) {
            try await RumbleAudio.validateForRetry(url, frames: 16_000)
        }
    }

    @Test func failedAppleRetryKeepsTheLimitAndDoesNotExposeFrameworkText() async throws {
        do {
            _ = try await KeyboardPackRecognition.finish(
                choice: russian, feedback: nil, recognize: { throw RumbleError.duration },
                installed: { _ in throw CocoaError(.fileReadCorruptFile) }
            )
            Issue.record("The retry could not recognize this clip")
        } catch let failure as KeyboardPackRetryFailure {
            #expect(failure.retry as? CocoaError == CocoaError(.fileReadCorruptFile))
            #expect(
                UserFacingError.message(for: failure, context: .transcription) == RumbleError.duration.errorDescription)
        }
        await #expect(throws: CancellationError.self) {
            try await KeyboardPackRecognition.finish(
                choice: russian, feedback: nil, recognize: { throw RumbleError.duration },
                installed: { _ in throw CancellationError() }
            )
        }
        await #expect(throws: EnglishOnce.Failure.empty) {
            try await KeyboardPackRecognition.finish(
                choice: russian, feedback: nil, recognize: { throw RumbleError.duration },
                installed: { _ in throw EnglishOnce.Failure.empty }
            )
        }
    }

    @Test func neverRetriesSilenceOrCancellationOrChangesLanguages() async throws {
        let english = SpeechLanguage(locale: Locale(identifier: "en-US"), module: .speech)
        await #expect(throws: RumbleError.duration) {
            try await KeyboardPackRecognition.finish(
                choice: russian, feedback: nil,
                recognize: { throw RumbleError.duration }, installed: { _ in ("partial", english) }
            )
        }
        await #expect(throws: RumbleError.memory) {
            try await KeyboardPackRecognition.finish(
                choice: russian, feedback: nil, recognize: { throw RumbleError.memory }, installed: { _ in nil }
            )
        }
        await #expect(throws: RumbleError.noSpeech) {
            try await KeyboardPackRecognition.finish(
                choice: russian, feedback: nil, recognize: { throw RumbleError.noSpeech },
                installed: { _ in
                    Issue.record("Silence must end quietly"); return nil
                }
            )
        }
        await #expect(throws: CancellationError.self) {
            try await KeyboardPackRecognition.finish(
                choice: russian, feedback: nil, recognize: { throw CancellationError() },
                installed: { _ in
                    Issue.record("Cancellation must end the turn"); return nil
                }
            )
        }
        await #expect(throws: RumbleError.decode) {
            try await KeyboardPackRecognition.finish(
                choice: .init(model: .rumble, language: .ukrainian), feedback: nil,
                recognize: {
                    Issue.record("Unsupported language"); return ""
                },
                installed: { _ in
                    Issue.record("Unsupported language"); return nil
                }
            )
        }
    }
}
