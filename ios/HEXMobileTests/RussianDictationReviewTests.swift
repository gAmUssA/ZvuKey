import Foundation
import Testing
@testable import HEX

struct RussianDictationReviewTests {
    private let usual = RussianReviewOptions(
        capitalize: true, endsWithPeriod: true, developerTerms: false, mayReplacePeriod: true
    )
    private let developer = RussianReviewOptions(
        capitalize: true, endsWithPeriod: true, developerTerms: true, mayReplacePeriod: true
    )

    @Test func deterministicReviewDoesNotCorrectGrammarOrGenerateWords() async {
        let checker = QuickFixChecker(russian: RussianGrammar(pack: nil)) { _, _ in
            Issue.record("Dictation never calls a generator")
            return nil
        }
        for (source, expected) in [
            ("привет как у тебя дела", "Привет, как у тебя дела?"),
            ("я думаю что он прав", "Я думаю, что он прав."),
            ("мы вернулись. ты дома?", "Мы вернулись. Ты дома?"),
            ("она пришел домой", "Она пришел домой."),
            ("открой гитхаб и запусти докер", "Открой гитхаб и запусти докер."),
            ("позвони мне когда приедешь!", "Позвони мне, когда приедешь!")
        ] {
            let result = await checker.reviewDictation(source, options: usual)
            #expect(result?.source == .russianDictation)
            #expect(result?.correction == expected)
        }
    }

    @Test func explicitTechnicalSpellingsOnly() {
        for (source, expected) in [
            ("запусти докер и открой гитхаб", "Запусти Docker и открой GitHub."),
            ("обнови приложение в Test Flight", "Обнови приложение в TestFlight."),
            ("запусти тест флайт на айфон", "Запусти TestFlight на iPhone."),
            ("установи пайтон и открой икскод", "Установи Python и открой Xcode."),
            ("обнови swift и api", "Обнови Swift и API."),
            ("проверь gitHub и iOS", "Проверь gitHub и iOS."),
            ("проверь версию TEST FLIGHT", "Проверь версию TEST FLIGHT."),
            ("открой проект в gIT Hub", "Открой проект в gIT Hub."),
            ("врач и доктор", "Врач и доктор."),
            ("доктор увидел питона", "Доктор увидел питона."),
            ("первая часть тест, флайт", "Первая часть тест, флайт.")
        ] {
            let review = RussianDictationReview(source, options: developer)
            #expect(review?.suggestion() == expected)
            #expect(RussianDictationReview(expected, options: developer)?.suggestion() == nil)
        }
    }

    @Test func retainExistingMarksAndRespectFormattingChoices() {
        let casual = RussianReviewOptions(
            capitalize: false, endsWithPeriod: false, developerTerms: false, mayReplacePeriod: false
        )
        let review = RussianDictationReview("если получится напиши мне", options: casual)
        #expect(review?.suggestion(marks: [10, 1, 10, 0]) == "если получится, напиши мне")
        #expect(review?.suggestion(marks: [1]) == nil)
        #expect(review?.suggestion(marks: [3, 4, 6, 7]) == nil)
        let question = RussianDictationReview("можно перенести встречу.", options: casual)
        #expect(question?.suggestion(marks: [10, 10, 2]) == nil)
        let auto = RussianDictationReview("Можно перенести встречу.", options: usual)
        #expect(auto?.suggestion(marks: [10, 10, 2]) == "Можно перенести встречу?")
        let spoken = RussianDictationReview("Всё, я приду!", options: usual)
        #expect(spoken?.suggestion(marks: [0, 10, 2]) == nil)
        let relative = RussianDictationReview("Это книга, автор которой мне знаком.", options: usual)
        #expect(relative?.modelInput == [])
        #expect(relative?.suggestion(marks: [10, 10, 1, 10, 10, 0]) == nil)
    }

    @Test func ineligibleDictationsNeverEnterThePunctuationModel() {
        for sample in [
            "", "нет", "hello world", "Hello from Москва", "Київ дуже гарний", "открой user@example.com",
            "открой https://пример.рф", "проверь мой код 30204", "проверь git_branch", "Привет #чат",
            "проверь этот my.app", "добавь в GitНub", "проверь два\nпункта", "открой папку /tmp",
            "пришли мне $HOME", "спасибо\u{202e} тебе", String(repeating: "да ", count: 41) + "нет",
            String(repeating: "я", count: 42) + " пришёл", String(repeating: "пример ", count: 35) + "конец"
        ] {
            #expect(RussianDictationReview(sample, options: developer) == nil, "\(sample)")
        }
    }

    @Test func capturePermissionsAndInstallationDefaults() throws {
        let suite = UUID().uuidString
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let setting = RussianReviewSettings(defaults: defaults)
        #expect(RussianReviewSettings(defaults: nil).mode == nil)
        #expect(setting.mode == nil)
        setting.developerTerms = true
        #expect(setting.mode == nil)
        setting.isEnabled = true
        var preferences = DictationPipeline.Preferences.current(style: .polished, review: setting)
        #expect(preferences.russianReview == .developer)
        setting.developerTerms = false
        #expect(setting.mode == .punctuation)
        #expect(preferences.russianReview == .developer)
        defaults.set(true, forKey: KeyboardIncognito.key)
        #expect(setting.mode == nil)
        preferences.lowercase = true
        let review = try #require(preferences.reviewOptions(for: stages(), language: "ru-RU", local: true))
        #expect(!review.capitalize)
        #expect(!review.developerTerms)
        preferences.lowercase = false
        preferences.style = .casual
        let casual = try #require(preferences.reviewOptions(for: stages(), language: "ru-RU", local: true))
        #expect(!casual.capitalize)
        #expect(!casual.endsWithPeriod)
    }

    @Test func reviewCannotOverrideVerbatimTranslationRemoteOrUserSpellings() {
        var prefs = DictationPipeline.Preferences(style: .polished)
        #expect(prefs.reviewOptions(for: stages(), language: "ru-RU", local: true) == nil)
        prefs.russianReview = .developer
        #expect(prefs.reviewOptions(for: stages(), language: "ru-RU", local: true) == developer)
        #expect(prefs.reviewOptions(for: stages(), language: "en_US", local: true) == developer)
        for language in ["bg", "uk-UA", "sr-Cyrl", "fr", "und"] {
            #expect(prefs.reviewOptions(for: stages(), language: language, local: true) == nil)
        }
        #expect(prefs.reviewOptions(for: stages(), language: "ru-RU", local: false) == nil)
        var translated = stages()
        translated.translated = "перевод"
        #expect(prefs.reviewOptions(for: translated, language: "ru-RU", local: true) == nil)
        translated.translated = nil
        translated.translationFailure = .init(
            .unsupported, source: .init(identifier: "ru"), target: .init(identifier: "en")
        )
        #expect(prefs.reviewOptions(for: translated, language: "ru-RU", local: true) == nil)
        prefs.style = .verbatim
        #expect(prefs.reviewOptions(for: stages(), language: "ru-RU", local: true) == nil)
        prefs.style = .polished
        prefs.vocabulary = ["Гитхаб"]
        #expect(prefs.reviewOptions(for: stages(), language: "ru-RU", local: true) == nil)
        prefs.vocabulary = []
        prefs.corrections = [.init(heard: "гид хаб", meant: "гитхаб")]
        #expect(prefs.reviewOptions(for: stages(), language: "ru-RU", local: true) == nil)
        prefs.replacements = prefs.corrections
        prefs.corrections = []
        #expect(prefs.reviewOptions(for: stages(), language: "ru-RU", local: true) == nil)
    }

    @Test func bridgeContainsOnlyPermissionsAndReadsOlderResults() throws {
        let result = KeyboardResult(id: "result", transcript: "тест для клавиатуры", russianReview: developer)
        let local = KeyboardLocalCapturePhase.finished(jobID: "job", result: result)
        let snapshot = try #require(local.snapshot(now: 100, loudnessDB: -60))
        let data = try JSONEncoder().encode(snapshot)
        let copy = try JSONDecoder().decode(KeyboardSnapshot.self, from: data)
        #expect(copy.russianReview == developer)
        #expect(copy.heard == nil)
        #expect(copy.stages == nil)
        let old = KeyboardSnapshot(state: .ready, heartbeat: 100, expiresAt: 160, transcript: "тест")
        let legacy = try JSONEncoder().encode(old)
        let payload = try #require(String(data: legacy, encoding: .utf8))
        #expect(!payload.contains("russianReview"))
        #expect(try JSONDecoder().decode(KeyboardSnapshot.self, from: legacy).russianReview == nil)
        let stale = KeyboardSnapshot(
            state: .transcribing, heartbeat: 1, expiresAt: 2, jobID: "job", resultID: "r",
            transcript: "текст", message: "old", messageAt: 1, russianReview: usual
        )
        #expect(stale.droppingStaleMessage(at: 200).russianReview == usual)
        #expect(stale.droppingOrphanedJob(at: 200).russianReview == usual)
    }

    @Test func preserveWholeVocabularyPhrasesWithoutBlockingSharedWords() {
        var prefs = DictationPipeline.Preferences(style: .polished)
        prefs.russianReview = .developer
        prefs.vocabulary = ["Открой терминал", "мой гитхаб"]
        #expect(prefs.reviewOptions(for: stages(), language: "ru-RU", local: true) == developer)
        prefs.vocabulary.append("Открой Гитхаб")
        #expect(prefs.reviewOptions(for: stages(), language: "ru-RU", local: true) == nil)
    }

    private func stages() -> DictationPipeline.Stages {
        let words = "открой гитхаб"
        return .init(heard: words, fixed: words, spelled: words, tagged: words, cleaned: words, formatted: words)
    }
}
