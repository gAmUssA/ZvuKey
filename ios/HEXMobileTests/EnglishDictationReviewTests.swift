import Foundation
import Testing
@testable import HEX

struct EnglishDictationReviewTests {
    private let checker = QuickFixChecker(russian: RussianGrammar(pack: nil)) { _, _ in
        Issue.record("Dictation spelling must never ask a generator to rewrite an utterance")
        return nil
    }

    @Test func optInTravelsWithTheOriginalAndNeverAddsAnotherTranscript() async throws {
        let suite = "ZvuKey.Tests.EnglishDictationReview.Capture"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defaults.removePersistentDomain(forName: suite)
        defer { defaults.removePersistentDomain(forName: suite) }
        let settings = RussianReviewSettings(defaults: defaults)
        settings.isEnabled = true
        let legacy = DictationPipeline.Preferences.current(style: .polished, review: settings)
        defaults.set(true, forKey: "settings.reviewEnglishSpelling")
        let enabled = DictationPipeline.Preferences.current(style: .polished, review: settings)
        defaults.set(false, forKey: "settings.reviewEnglishSpelling")
        let input = "Плис open the pull request."
        let stages = await DictationPipeline(preferences: enabled, language: "en-US").run(input)
        let original = try #require(legacy.reviewOptions(for: stages, language: "en-US", local: true))
        let options = try #require(enabled.reviewOptions(for: stages, language: "en-US", local: true))
        #expect(original != options)
        #expect(stages.formatted == input)
        #expect(await checker.reviewDictation(input, options: original) == nil)
        let result = KeyboardResult(id: "test", transcript: input, russianReview: options)
        let finished = KeyboardLocalCapturePhase.finished(jobID: "spelling", result: result)
        let snapshot = try #require(finished.snapshot(now: 100, loudnessDB: -60))
        let data = try JSONEncoder().encode(snapshot)
        let payload = try #require(String(data: data, encoding: .utf8))
        #expect(!payload.contains("Please"))
        let copy = try JSONDecoder().decode(KeyboardSnapshot.self, from: data)
        #expect(copy.transcript == input)
        #expect(copy.heard == nil)
        #expect(copy.stages == nil)
        let permissions = try #require(copy.russianReview)
        let review = await checker.reviewDictation(input, options: permissions)
        #expect(review?.correction == "Please open the pull request.")
    }

    @Test func spellingHandlesWholeSentencesAndMixedTranscripts() async throws {
        let options = try JSONDecoder().decode(RussianReviewOptions.self, from: Data("""
        {"capitalize":true,"endsWithPeriod":true,"developerTerms":false,"mayReplacePeriod":false,
         "englishSpelling":"standard"}
        """.utf8))
        for (source, expected) in [
            ("Май нейм из Виктор.", "My name is Victor."),
            ("Сенд ми зе линк, плиз.", "Send me the link, please."),
            ("I need this by фрайдэй.", "I need this by Friday."),
            ("Плис опен зе пул реквест.", "Please open the pull request."),
            ("Эврисинг из воркинг нау.", "Everything is working now."),
            ("Хау ар ю тудэй?", "How are you today?"),
            ("Кэн ю хелп ми?", "Can you help me?"),
            ("Летс мейк э квик кол!", "Let's make a quick call!"),
            ("Please schedule a митинг tomorrow.", "Please schedule a meeting tomorrow."),
            ("I'll send the репорт tomorrow.", "I'll send the report tomorrow."),
            ("Плиз send the QA team a линк.", "Please send the QA team a link.")
        ] {
            let result = await checker.reviewDictation(source, options: options)
            #expect(result?.correction == expected, "\(source)")
            #expect(await checker.reviewDictation(expected, options: options) == nil)
        }
    }

    @Test func englishSpellingNeedsASentenceAndIndependentEnglishCues() async throws {
        let options = try JSONDecoder().decode(RussianReviewOptions.self, from: Data("""
        {"capitalize":true,"endsWithPeriod":true,"developerTerms":false,"mayReplacePeriod":false,
         "englishSpelling":"standard"}
        """.utf8))
        let punctuationOnly = RussianReviewOptions(
            capitalize: true, endsWithPeriod: true, developerTerms: false, mayReplacePeriod: false
        )
        for source in [
            "Плиз.", "Пул реквест.", "Май из мая.", "Это май, это мой мир.", "Бай бай бай.",
            "Он купил билет на митинг.", "Хороший зум на камере.", "У него есть чек и карта.",
            "Напиши мне в чат, плиз.", "Please позвони мне завтра.", "Открой GitHub, please.",
            "I met Виктор today.", "My name is Анна.", "I like май.", "The code is код.",
            "Send me the link, please.", "Please send the линк and незнакомое.",
            "Плиз send a линк. Привет.", "ПЛИЗ send the link.", "Сенд ми GitНub, плиз.",
            "Please check the гитхаб.", "Плиз send tеst.", "Плиз send v1.", "Плиз send my.app.",
            "Плиз send my@example.com.", "Плиз send /tmp.", "Плиз send user_id.", "Плиз send #чат.",
            "Плиз send the \u{202e}линк.", "Плиз send\nme the link.", "Плиз  send me the link.",
            "Плиз send me " + String(repeating: "a", count: 41) + ".",
            "Плиз " + String(repeating: "please ", count: 35) + "now.",
            "Плиз " + String(repeating: "do ", count: 39) + "it."
        ] {
            let original = await checker.reviewDictation(source, options: punctuationOnly)
            #expect(await checker.reviewDictation(source, options: options) == original, "\(source)")
        }
    }

    @Test func capturedAndLivePermissionsAreBothNeeded() throws {
        let suite = "ZvuKey.Tests.EnglishDictationReview.Permissions"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defaults.removePersistentDomain(forName: suite)
        defer { defaults.removePersistentDomain(forName: suite) }
        let settings = RussianReviewSettings(defaults: defaults)
        #expect(!settings.englishSpelling)
        settings.englishSpelling = true
        #expect(settings.mode == nil)
        settings.isEnabled = true
        let enabled = try #require(settings.mode)
        #expect(enabled.englishSpelling)
        #expect(!enabled.developerTerms)
        let options = try #require(permissions(enabled))
        #expect(options.englishSpelling == .standard)
        #expect(enabled.allows(options))
        settings.englishSpelling = false
        #expect(settings.mode?.allows(options) == false)
        let punctuation = try #require(permissions(.punctuation))
        #expect(enabled.allows(punctuation))
        settings.developerTerms = true
        settings.englishSpelling = true
        let both = try #require(permissions(settings.mode))
        #expect(both.developerTerms)
        #expect(both.englishSpelling == .standard)
        #expect(settings.mode?.allows(both) == true)
        #expect(!enabled.allows(both))
        defaults.set(true, forKey: KeyboardIncognito.key)
        #expect(settings.mode == nil)
        #expect(RussianReviewSettings(defaults: nil).mode == nil)
    }

    @Test func russianFunctionWordsAreNotEnoughToTurnRussianIntoEnglish() async throws {
        let options = try #require(permissions(.init(englishSpelling: true)))
        for text in ["Вот он, митинг.", "Вот он, Тим.", "Он из Нью-Йорка.", "Вот он, релиз."] {
            #expect(await checker.reviewDictation(text, options: options)?.source != .englishDictation, "\(text)")
        }
        for (input, expected) in [
            ("Вот из зис?", "What is this?"),
            ("Ай лав ю.", "I love you."),
            ("Ду ю спик инглиш?", "Do you speak English?"),
            ("Май нейм из Виктор.", "My name is Victor."),
            ("Please reschedule the митинг.", "Please reschedule the meeting.")
        ] {
            #expect(await checker.reviewDictation(input, options: options)?.correction == expected, "\(input)")
        }
    }

    private func permissions(_ mode: RussianReviewSettings.Mode?) -> RussianReviewOptions? {
        let words = "Плиз send the link."
        let stages = DictationPipeline.Stages(
            heard: words, fixed: words, spelled: words, tagged: words, cleaned: words, formatted: words
        )
        let preferences = DictationPipeline.Preferences(style: .polished, russianReview: mode)
        return preferences.reviewOptions(for: stages, language: "ru-RU", local: true)
    }

    @Test func respectStyleAndPreserveExistingWordsAndPunctuation() async throws {
        let mode = RussianReviewSettings.Mode(englishSpelling: true)
        var preferences = DictationPipeline.Preferences(style: .casual, russianReview: mode)
        let words = "Плиз send me the link by фрайдей!"
        let stages = DictationPipeline.Stages(
            heard: words, fixed: words, spelled: words, tagged: words, cleaned: words, formatted: words
        )
        let casual = try #require(preferences.reviewOptions(for: stages, language: "en_GB", local: true))
        let result = await checker.reviewDictation(words, options: casual)
        #expect(result?.source == .englishDictation)
        #expect(result?.correction == "please send me the link by Friday!")
        preferences.style = .polished
        preferences.lowercase = true
        let lowercase = try #require(preferences.reviewOptions(for: stages, language: "ru", local: true))
        #expect(lowercase.englishSpelling == .lowercase)
        #expect(await checker.reviewDictation("ай нид зис бай фрайдей", options: lowercase)?.correction
            == "i need this by friday")
        preferences.vocabulary = ["Фрайдей"]
        #expect(preferences.reviewOptions(for: stages, language: "en", local: true) == nil)
        preferences.vocabulary = []
        #expect(preferences.reviewOptions(for: stages, language: "fr", local: true) == nil)
        #expect(preferences.reviewOptions(for: stages, language: "en", local: false) == nil)
        preferences.style = .verbatim
        #expect(preferences.reviewOptions(for: stages, language: "en", local: true) == nil)
    }

    @Test func aSingleUnlistedSpellingNeedsEnglishNeighborsAndALexicalMatch() async throws {
        let options = try #require(permissions(.init(englishSpelling: true)))
        for (text, proposal) in [
            ("Check the деплоймент please.", "Check the deployment please."),
            ("I left my лэптоп at home.", "I left my laptop at home."),
            ("Please send the конфирмейшн email.", "Please send the confirmation email."),
            ("Плиз чек зе коннекшн.", "Please check the connection."),
            ("Can you see what вержн is installed?", "Can you see what version is installed?")
        ] {
            let result = await checker.reviewDictation(text, options: options)
            #expect(result?.correction == proposal, "\(text)")
            #expect(result?.source == .englishDictation)
        }
        for text in [
            "Please open the магазин.", "You can check the кабинет.", "Please check the пример.",
            "Please check the оптимистик.", "Please show the невер one.", "Please call the Лэптоп.",
            "Check the деплоймент and the лэптоп.", "Please open the гитхаб.", "See my Анна.",
            "Please check the " + String(repeating: "и", count: 19) + ".", "Please check the 123."
        ] {
            #expect(await checker.reviewDictation(text, options: options) == nil, "\(text)")
        }
    }
}

extension EnglishDictationReviewTests {
    @Test func technicalSpellingsKeepTheirOwnOptIn() async throws {
        let both = try #require(permissions(.init(developerTerms: true, englishSpelling: true)))
        let spelling = try #require(permissions(.init(englishSpelling: true)))
        let input = "Плиз open the гитхаб page."
        #expect(await checker.reviewDictation(input, options: both)?.correction == "Please open the GitHub page.")
        #expect(await checker.reviewDictation(input, options: spelling) == nil)
        for (utterance, suggestion) in [
            ("Опен гит хаб энд чек зе лэйтест релиз.", "Open GitHub and check the latest release."),
            ("Please check the build in Тест Флайт.", "Please check the build in TestFlight."),
            ("Плиз open икс код, now.", "Please open Xcode, now.")
        ] {
            let offer = await checker.reviewDictation(utterance, options: both)
            #expect(offer?.source == .englishDictation, "\(utterance)")
            #expect(offer?.correction == suggestion, "\(utterance)")
            #expect(await checker.reviewDictation(utterance, options: spelling)?.source != .englishDictation)
        }
        for utterance in ["Плиз open гит, хаб now.", "Плиз open ГИТ хаб now."] {
            #expect(await checker.reviewDictation(utterance, options: both)?.source != .englishDictation)
        }
        let latin = await checker.reviewDictation("Плиз open git hub now.", options: both)
        #expect(latin?.correction == "Please open git hub now.")
        let russian = await checker.reviewDictation("Открой гитхаб и запусти докер.", options: both)
        #expect(russian?.correction == "Открой GitHub и запусти Docker.")
        #expect(russian?.source == .russianDictation)
    }

    @Test func everydayRequestsPreserveTimingAndNegation() async throws {
        let options = try #require(permissions(.init(englishSpelling: true)))
        for (source, expected) in [
            ("Ду нот делит зэ бэкап.", "Do not delete the backup."),
            ("Опен зе браузер энд рефреш зе пейдж.", "Open the browser and refresh the page."),
            ("Ай вил би зэр ин файв минитс.", "I will be there in five minutes."),
            ("Си ю томорроу!", "See you tomorrow!"),
            ("Ай диднт гет ёр имейл.", "I didn't get your email."),
            ("Куд ю плиз кол ми бэк?", "Could you please call me back?"),
            ("Ай вуд лайк э кап ов кофи.", "I would like a cup of coffee."),
            ("Летс скеджул э митинг фор мандей.", "Let's schedule a meeting for Monday."),
            ("Кэн уи мув зе митинг ту фрайдей?", "Can we move the meeting to Friday?"),
            ("Ай хав э квесчен фор ю.", "I have a question for you."),
            ("Плиз send the slides to my инбокс.", "Please send the slides to my inbox.")
        ] {
            let result = await checker.reviewDictation(source, options: options)
            #expect(result?.correction == expected, "\(source)")
        }
    }

    @Test func checkedWordsNeedBothDictionariesAndCannotCrossAComma() async throws {
        let options = try #require(permissions(.init(englishSpelling: true)))
        let review = try #require(EnglishDictationReview("I left my лэптоп at home.", options: options))
        #expect(review.suggestion() == nil)
        #expect(await review.checkedSuggestion() == "I left my laptop at home.")
        for text in [
            "I left my, лэптоп at home.", "Please show my принтер.", "Please check the ииииииии.",
            "Please send a репорть.", "I opened the магазин.", "Can you send the ГитХаб link?"
        ] {
            #expect(await checker.reviewDictation(text, options: options) == nil, "\(text)")
        }
    }

    @Test func joinsAndEndingsNeedIndependentEnglishEvidence() async throws {
        let options = try #require(permissions(.init(englishSpelling: true)))
        for (source, expected) in [
            ("Кэн ю чек зелоги.", "Can you check the logs."),
            ("Please open зэлинк.", "Please open the link."),
            ("Сент ми зе линг плиз.", "Send me the link please."),
            ("Could you share the линг?", "Could you share the link?"),
            ("Плиз чек зе деплойment энд let me know.", "Please check the deployment and let me know."),
            ("Please check the деплойment.", "Please check the deployment."),
            ("Is it воркing now?", "Is it working now?")
        ] {
            let proposal = await checker.reviewDictation(source, options: options)
            #expect(proposal?.source == .englishDictation, "\(source)")
            #expect(proposal?.correction == expected, "\(source)")
            #expect(await checker.reviewDictation(expected, options: options) == nil)
        }
    }

    @Test func skipNamesHomophonesAndUnrelatedMixedScriptWords() async throws {
        let options = try #require(permissions(.init(englishSpelling: true)))
        for text in [
            "Please send this to Линг.", "Can you see the линг?", "Please send the Линг.",
            "Send me, the линг please.", "Please send the, линг.", "Please open, зелоги.",
            "Please check the локс.", "Кен ю чек зе локс.", "Я проверю зелоги.",
            "Он из зелоги.", "Кэн ю чек зеленый.", "Can you check the locks?",
            "Please send the линг and check зелоги.", "Please check зелоги and the лэптоп.",
            "Please check the Деплойment.", "Please check the деплойMENT.", "Please check the деплоyment.",
            "Please check my воркIng.", "Please check the опенAI.", "Please check the aрр.",
            "Please check the деплойment.txt.", "Please check the, деплойment.", "Please check логи.",
            "Кэн ю чек зелоги? Потом.", "Ай нид здесь бай фрайдей."
        ] {
            let result = await checker.reviewDictation(text, options: options)
            #expect(result?.source != .englishDictation, "\(text)")
        }
    }

    @Test func skipUnclearDurationsRatherThanInventMissingWords() async throws {
        let options = try #require(permissions(.init(englishSpelling: true)))
        for text in ["Ай вил би зе файв минутс.", "Please wait for the файв минутс."] {
            #expect(await checker.reviewDictation(text, options: options) == nil)
        }
        let clear = await checker.reviewDictation("Please wait for файв минутс.", options: options)
        #expect(clear?.correction == "Please wait for five minutes.")
    }

    @MainActor @Test func nextBuildExplainsWhereToTurnOnEnglishSpelling() throws {
        let news = try #require(WhatsNew.release(forAppVersion: "1.0.0", build: 8))
        #expect(news.minimumBuild == 8)
        let details = news.items.map { String(localized: $0.detail) }.joined(separator: " ")
        for cue in [
            "фрайдей", "Friday", "×", String(localized: "Review"), String(localized: "Apply"),
            String(localized: "Dictation review"), String(localized: "Review after dictation"),
            String(localized: "English spelling")
        ] {
            #expect(details.contains(cue), "Missing setup or preview cue: \(cue)")
        }
    }
}
