@testable import HEX
import Testing
import UIKit

@MainActor
struct RussianTapCorrectionTests {
    private final class DictionaryFixture: TextChecking {
        var words = Set(["спасибо", "спасиб", "хорошо", "сегодня", "пожалуйста", "сейчас", "завтра"])
        var alternatives: [String] = []
        func isWordValid(_ word: String) -> Bool { words.contains(word.lowercased()) }
        func guesses(for _: String) -> [String] { alternatives }
        func completions(for _: String) -> [String] { [] }
    }

    private func withEngine(_ test: (AutocorrectEngine, DictionaryFixture) -> Void) throws {
        let name = "RussianTap-\(UUID())"
        let defaults = try #require(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        let checker = DictionaryFixture()
        let engine = AutocorrectEngine(checker: checker, learnedWords: LearnedWordsStore(defaults: defaults))
        engine.setLanguage(.russian, available: ["ru_RU"])
        test(engine, checker)
    }

    private func onSpace(_ engine: AutocorrectEngine, _ input: String) -> String? {
        engine.replacementOnSpace(beforeInput: input, field: .text, autocorrectionType: .default)?.replacement
    }

    @Test(arguments: [
        ["спасибо", "спасиб"],
        ["спасиб", "спасибо"],
        ["спасиб", "спасли", "спасти", "спасал", "спасение", "спасатель", "спас", "спасло", "спасибо"],
        ["спасиб"], []
    ])
    func repairsLastTapRegardlessOfGuessOrder(_ guesses: [String]) throws {
        try withEngine { engine, checker in
            checker.alternatives = guesses
            #expect(onSpace(engine, "хорошо спасибл") == "спасибо")
            #expect(onSpace(engine, "Спасибл") == "Спасибо")
            let strip = engine.suggestions(beforeInput: "спасибл", field: .text, autocorrectionType: .default)
            #expect(strip.dropFirst().first?.replacement == "спасибо")
        }
    }

    @Test func requiresOneNeighborOnTheDrawnKeysAndADictionaryWord() throws {
        try withEngine { engine, checker in
            #expect(onSpace(engine, "хорошл") == "хорошо")
            #expect(onSpace(engine, "сегоднч") == "сегодня")
            #expect(onSpace(engine, "пожалуйстп") == "пожалуйста")
            #expect(onSpace(engine, "завтрп") == "завтра")
            #expect(onSpace(engine, "сейчам") == "сейчас")
            #expect(onSpace(engine, "спасибх") == nil)
            #expect(onSpace(engine, "спассибл") == nil)
            #expect(onSpace(engine, "спасиб") == nil)
            #expect(onSpace(engine, "спасибo") == nil) // Latin o
            #expect(onSpace(engine, "спасИбл") == nil)
            #expect(onSpace(engine, "СПАСИБЛ") == nil)
            engine.setKeys(.russianPhonetic, letters: .own)
            #expect(onSpace(engine, "сегоднч") == nil)
            #expect(onSpace(engine, "сегоднш") == "сегодня")
            engine.setKeys(.russianPhonetic, letters: .yaverty)
            #expect(onSpace(engine, "сегоднш") == nil)
            #expect(onSpace(engine, "сегоднв") == "сегодня")
            engine.setKeys(.russian, letters: .own)
            checker.words.remove("спасибо")
            #expect(onSpace(engine, "спасибл") == nil)
            engine.setLanguage(.russian, available: [])
            checker.words.insert("спасибо")
            #expect(onSpace(engine, "спасибл") == nil)
            engine.setLanguage(.ukrainian, available: ["uk_UA"])
            #expect(onSpace(engine, "спасибл") == nil)
        }
    }

    @Test func respectsAutocorrectControlsAndLiteralWords() throws {
        try withEngine { engine, checker in
            let token = "спасибл"
            checker.words.insert(token)
            #expect(onSpace(engine, token) == nil)
            checker.words.remove(token)
            engine.isEnabled = false
            #expect(onSpace(engine, token) == nil)
            engine.isEnabled = true
            #expect(engine.replacementOnSpace(beforeInput: token, field: .email, autocorrectionType: .default) == nil)
            #expect(engine.replacementOnSpace(beforeInput: token, field: .text, autocorrectionType: .no) == nil)
            engine.blockedSuggestions = SuggestionBlockList(["спасибо"])
            #expect(onSpace(engine, token) == nil)
            engine.blockedSuggestions = SuggestionBlockList()
            #expect(onSpace(engine, token) == "спасибо")
            engine.suppressAndKeep(token)
            #expect(onSpace(engine, token) == nil)
        }
    }

    @Test func ordinaryInflectionsAndTransliterationDoNotUseTheShortcut() throws {
        try withEngine { engine, checker in
            checker.words.insert("девочка")
            #expect(onSpace(engine, "девочкп") == nil)
            #expect(onSpace(engine, "спасибо") == nil)
            engine.setLanguage(.russianTranslit, available: ["ru"])
            #expect(onSpace(engine, "спасибл") == nil)
            #expect(engine.russianFinalTap("спасибо") == nil)
        }
    }
}
