import Foundation
@testable import HEX
import Testing
import UIKit

@MainActor
struct TinyASRRoutingTests {
    @Test func optInIsSeparateFromTheAppAndRespectsAvailability() throws {
        let suite = UUID().uuidString
        let store = try #require(UserDefaults(suiteName: suite))
        defer { store.removePersistentDomain(forName: suite) }
        let tiny = KeyboardPackSettings(.tinyASR, defaults: store)
        let usual = LanguageSettings(defaults: store)
        usual.dictationLanguage = "ru-RU"
        usual.gigaAMModel = .multilingual
        let keyboard = KeyboardSelfDictation(defaults: store)
        #expect(tiny.active(hasFiles: true) == nil)
        tiny.switchLanguage(to: "en-US")
        #expect(tiny.language == nil)
        #expect(keyboard.handoffReason(osMajorVersion: 26) == .gigaAM)
        #expect(keyboard.handoffReason(osMajorVersion: 18, packReady: true) == .gigaAM)
        #expect(keyboard.handoffReason(osMajorVersion: 26, packReady: true) == nil)
        #expect(keyboard.handoffReason(osMajorVersion: 26, hasMemoryToStart: false, packReady: true) == .memory)
        KeyboardCaptureAvailability(defaults: store).record(.init(hasGetUserMedia: false, hasAudioContext: true))
        #expect(keyboard.handoffReason(osMajorVersion: 26, packReady: true) == .webCapture)
        guard #available(iOS 26.0, *) else { return }
        tiny.language = .russian
        #expect(tiny.active(hasFiles: false) == nil)
        #expect(tiny.active(hasFiles: true) == .russian)
        for language in KeyboardPackLanguage.allCases {
            tiny.switchLanguage(to: language.locale)
            #expect(tiny.active(hasFiles: true) == language)
            tiny.switchLanguage(to: "de-DE")
            tiny.switchLanguage(to: nil)
            #expect(tiny.language == language)
            #expect(usual.dictationLanguage == "ru-RU")
            #expect(usual.gigaAMModel == .multilingual)
        }
        usual.setEnglishOnly(true)
        #expect(tiny.active(hasFiles: true) == nil)
        usual.setEnglishOnly(false)
        tiny.loadGuard.setAside()
        #expect(tiny.active(hasFiles: true) == nil)
        tiny.loadGuard.forget()
        #expect(tiny.active(hasFiles: true) == .ukrainian)
        tiny.language = nil
        #expect(store.object(forKey: KeyboardPack.tinyASR.key) == nil)
    }

    @Test func settingsPreviewShowsTheColdAndWarmRoutes() {
        var state = KeyboardSpeechRoute.State(
            pack: .init(model: .tinyASR, language: .english), gigaAM: .developer, needsApp: true
        )
        #expect(state.active(warm: false) == .inKeyboard("TinyASR Lite · English"))
        #expect(state.active(warm: true) == .warmSession)
        #expect(state.preview(for: .developer) == .opensApp)
        state.captureUnavailable = true
        #expect(state.active(warm: false) == .opensApp)
    }

    @Test func waveformMenuOffersExactlyTheThreeLiteLanguages() throws {
        let menu = HexStyleMenuView(frame: CGRect(x: 0, y: 0, width: 320, height: 216))
        menu.anchor = CGRect(x: 8, y: 4, width: 45, height: 42)
        menu.languageChoices = ["de-DE"]
        menu.moreLanguages = ["ja-JP"]
        menu.englishOnly = false
        menu.speechPack = .tinyASR
        var picked: [String?] = []
        menu.onLanguage = { picked.append($0) }
        for language in KeyboardPackLanguage.allCases {
            menu.dictationLanguage = language.locale
            menu.show(page: .languages)
            menu.layoutIfNeeded()
            let panel = try #require(menu.subviews.first)
            let list = try #require(panel.subviews.compactMap { $0 as? UIScrollView }.first)
            let rows = list.subviews.compactMap { $0 as? UIControl }
            #expect(rows.compactMap(\.accessibilityLabel) == ["Русский", "English", "Українська"])
            let selected = rows.filter { $0.accessibilityTraits.contains(.selected) }
            #expect(selected.count == 1)
            #expect(selected.first?.accessibilityLabel == language.name)
            selected.first?.sendActions(for: .touchUpInside)
        }
        #expect(picked == ["ru-RU", "en-US", "uk-UA"])
    }

    @Test func onlyTheOriginalRegularFieldAndLanguageCanReceiveWords() throws {
        let appearance = UUID()
        let document = UUID()
        let suite = UUID().uuidString
        let store = try #require(UserDefaults(suiteName: suite))
        defer { store.removePersistentDomain(forName: suite) }
        let tinyEnglish = KeyboardPackChoice(model: .tinyASR, language: .english)
        let pack = TinyASRPack(root: FileManager.default.temporaryDirectory)
        func field(
            shown: UUID? = nil, id: UUID? = nil, connected: Bool = true, visible: Bool = true,
            fullAccess: Bool = true, secure: Bool = false, content: UITextContentType? = nil,
            keyboard: UIKeyboardType = .default
        ) -> AstraField {
            AstraField(
                appearance: shown ?? appearance, document: connected ? id ?? document : nil,
                visible: visible, fullAccess: fullAccess, secure: secure, content: content,
                keyboard: keyboard, lab: AstraDictation(defaults: store, relay: nil)
            )
        }
        let blockedFields: [AstraField?] = [
            nil, field(connected: false), field(visible: false), field(fullAccess: false),
            field(secure: true), field(content: .password), field(content: .oneTimeCode),
            field(content: .newPassword), field(content: .username), field(content: .creditCardNumber),
            field(content: .emailAddress), field(keyboard: .emailAddress), field(content: .URL),
            field(content: .telephoneNumber), field(keyboard: .URL), field(keyboard: .numberPad)
        ]
        for blocked in blockedFields {
            #expect(KeyboardPackRequest(choice: tinyEnglish, field: blocked, tiny: pack) == nil)
        }
        #expect(KeyboardPackRequest(choice: tinyEnglish, field: field(), tiny: nil) == nil)
        let request = try #require(KeyboardPackRequest(choice: tinyEnglish, field: field(), tiny: pack))
        #expect(request.matches(field: field(), choice: tinyEnglish))
        #expect(!request.matches(field: field(id: UUID()), choice: tinyEnglish))
        #expect(!request.matches(field: field(shown: UUID()), choice: tinyEnglish))
        #expect(!request.matches(field: field(), choice: .init(model: .tinyASR, language: .russian)))
        #expect(!request.matches(field: field(), choice: nil))
        #expect(!request.matches(field: nil, choice: tinyEnglish))
        store.set(true, forKey: KeyboardIncognito.key)
        #expect(!request.matches(field: field(), choice: tinyEnglish))
        #expect(field().permitsLocalRecognition)
        #expect(!field().permitsLocalFeedback)
    }

    @Test func oneRequestOwnsOnlyOneRecording() async throws {
        let file = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString + ".wav")
        defer { try? FileManager.default.removeItem(at: file) }
        let field = AstraField(
            appearance: UUID(), document: UUID(), visible: true, fullAccess: true,
            secure: false, content: nil, keyboard: .default, lab: AstraDictation(defaults: nil, relay: nil)
        )
        let tinyEnglish = KeyboardPackChoice(model: .tinyASR, language: .english)
        let pack = TinyASRPack(root: file.deletingLastPathComponent())
        let request = try #require(KeyboardPackRequest(choice: tinyEnglish, field: field, tiny: pack))
        let writer = try request.openRecording(at: file, sampleRate: 48000)
        let decoder = try #require(request.stream)
        #expect(throws: TinyASRError.busy) { try request.openRecording(at: file, sampleRate: 16000) }
        #expect(request.stream === decoder)
        decoder.cancel()
        let frames = try writer.finish()
        await #expect(throws: CancellationError.self) { try await decoder.finish(frames: frames) }
    }

    @Test func optionalReportIdentifiesTheActualRecognizerAndFallbackReason() async throws {
        let suite = UUID().uuidString
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let field = AstraField(
            appearance: UUID(), document: UUID(), visible: true, fullAccess: true,
            secure: false, content: nil, keyboard: .default, lab: AstraDictation(defaults: defaults, relay: nil)
        )
        let reports = LocalDictationReports(defaults: defaults)
        reports.enabled = true
        let speech = SpeechLanguage(locale: Locale(identifier: "uk-UA"), module: .speech)
        let cases: [(TinyASRError?, LocalDictationReport.Fallback?)] = [
            (nil, nil), (.memory, .memory), (.busy, .busy), (.duration, .duration),
            (.integrity, .unavailable), (.load, .loading), (.decode, .failed)
        ]
        for (error, reason) in cases {
            let feedback = try #require(KeyboardDictationFeedback(
                id: UUID().uuidString, field: field, remote: false, reports: reports
            ))
            let start = ContinuousClock.now
            #expect(feedback.stop(in: field, available: 24 << 20, at: start))
            let result = try await KeyboardPackRecognition.finish(
                choice: .init(model: .tinyASR, language: .ukrainian), feedback: feedback,
                recognize: {
                    if let error { throw error }
                    return "Привіт"
                },
                installed: { _ in ("Привіт", speech) }
            )
            #expect(feedback.attempted == result.recognizer)
            feedback.finish(in: field, source: .keyboard, outcome: .recognized,
                            recognizer: result.recognizer, at: start + .milliseconds(50))
            #expect(reports.latest() == LocalDictationReport(
                source: .keyboard, outcome: .recognized, recognizer: error == nil ? .tinyASRLite : .appleSpeech,
                fallback: reason, milliseconds: 50, freeMiB: 24
            ))
        }
    }

    @Test func fallbackUsesOnlyAnInstalledLanguageAndNeverRetriesSilenceOrCancellation() async throws {
        let english = Locale(identifier: "en-US")
        let russian = Locale(identifier: "ru-RU")
        #expect(InstalledSpeech.installed(for: "uk-UA", speech: [english], dictation: [russian]) == nil)
        let speech = try #require(InstalledSpeech.installed(for: "ru-RU", speech: [english], dictation: [russian]))
        let spoken = try await KeyboardPackRecognition.finish(
            choice: .init(model: .tinyASR, language: .russian), feedback: nil,
            recognize: { "Привет" },
            installed: { _ in Issue.record("Unexpected fallback"); return nil }
        )
        #expect(spoken.recognizer == .tinyASRLite)
        #expect(spoken.language.locale == russian)
        for error in [TinyASRError.memory, .load, .integrity, .busy, .duration, .decode] {
            let fallback = try await KeyboardPackRecognition.finish(
                choice: .init(model: .tinyASR, language: .russian), feedback: nil,
                recognize: { throw error },
                installed: { locale in
                    #expect(locale == "ru-RU")
                    return ("Привет", speech)
                }
            )
            #expect(fallback.recognizer == .appleSpeech)
            #expect(fallback.language.locale == russian)
        }
        await #expect(throws: TinyASRError.memory) {
            try await KeyboardPackRecognition.finish(
                choice: .init(model: .tinyASR, language: .ukrainian), feedback: nil,
                recognize: { throw TinyASRError.memory },
                installed: { _ in ("Привет", speech) }
            )
        }
        await #expect(throws: TinyASRError.load) {
            try await KeyboardPackRecognition.finish(
                choice: .init(model: .tinyASR, language: .english), feedback: nil,
                recognize: { throw TinyASRError.load }, installed: { _ in nil }
            )
        }
        await #expect(throws: TinyASRError.noSpeech) {
            try await KeyboardPackRecognition.finish(
                choice: .init(model: .tinyASR, language: .russian), feedback: nil,
                recognize: { throw TinyASRError.noSpeech },
                installed: { _ in Issue.record("No fallback for silence"); return nil }
            )
        }
        await #expect(throws: CancellationError.self) {
            try await KeyboardPackRecognition.finish(
                choice: .init(model: .tinyASR, language: .english), feedback: nil,
                recognize: { throw CancellationError() },
                installed: { _ in Issue.record("No fallback for cancelled audio"); return nil }
            )
        }
    }
}
