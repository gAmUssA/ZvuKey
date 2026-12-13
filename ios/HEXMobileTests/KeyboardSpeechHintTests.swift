import UIKit
import XCTest
@testable import HEX

@MainActor
final class KeyboardSpeechHintTests: XCTestCase {
    private let suite = UUID().uuidString
    private var defaults: UserDefaults!
    private var store: LearnedWordsStore!
    private var settings: KeyboardSpeechHints { KeyboardSpeechHints(defaults: defaults) }
    private var journal: TypingJournalSettings { TypingJournalSettings(defaults: defaults) }
    private var countKey: String { LearnedWordsStore.defaultsKey + ".speechDays" }

    override func setUp() async throws {
        defaults = UserDefaults(suiteName: suite)!
        store = LearnedWordsStore(defaults: defaults)
    }

    override func tearDown() async throws {
        defaults.removePersistentDomain(forName: suite)
    }

    private func values() throws -> [String: KeyboardSpeechHints.Use] {
        let data = try XCTUnwrap(defaults.data(forKey: countKey))
        return try JSONDecoder().decode([String: KeyboardSpeechHints.Use].self, from: data)
    }

    func testVocabularyAndCorrectionsFirstWithNoFormattingSideEffects() async {
        let preferences = DictationPipeline.Preferences(
            style: .polished, vocabulary: ["WindWard"],
            corrections: [.init(heard: "blue sale", meant: "BlueSail")])
        for word in ["windward", "bluesail", "quilltown", "stonehelm"] { store.learn(word) }
        XCTAssertFalse(settings.isEnabled)
        XCTAssertNil(defaults.data(forKey: countKey))
        let base = preferences.recognitionHints
        let off = await settings.adding(to: base, language: "en-US", eligible: true)
        XCTAssertEqual(off, ["WindWard", "BlueSail"])
        settings.isEnabled = true
        let blocked = SuggestionBlockSettings(defaults: defaults)
        blocked.isEnabled = true
        blocked.block("STONEHELM")
        let on = await settings.adding(to: base, language: "en-US", eligible: true)
        XCTAssertEqual(on, ["WindWard", "BlueSail", "quilltown"])
        XCTAssertEqual(preferences.recognitionHints, base)
        XCTAssertEqual(preferences.vocabulary, ["WindWard"])
        let full = (0..<100).map { "term\($0)" }
        let unchanged = await settings.adding(to: full, language: "en-US", eligible: true)
        XCTAssertEqual(unchanged, full)
    }

    func testRankRareThenRecentFrequentWordsWithinAStrictBudget() {
        let words = ["ordinary", "sablewing", "lightbay", "spirewood", "marblewick"]
        let uses: [String: KeyboardSpeechHints.Use] = [
            "ordinary": .init(day: 92, credits: 40),
            "sablewing": .init(day: 2, credits: 8),
            "lightbay": .init(day: 92, credits: 2)
        ]
        let base = (0..<96).map { "term\($0)" }
        let ranked = KeyboardSpeechHints.ranked(base: base, words: words, uses: uses, today: 92,
                                                blocked: .init(), known: { $0 == "ordinary" })
        XCTAssertEqual(ranked, base + ["lightbay", "sablewing", "marblewick", "spirewood"])
        let unscored = KeyboardSpeechHints.ranked(base: [], words: words, uses: [:], today: 92,
                                                  blocked: .init(), known: { _ in false })
        XCTAssertEqual(unscored, Array(words.reversed()))
    }

    func testProbeAndHintCapsOnFullList() {
        func word(_ n: Int) -> String {
            "quill" + [n / 676, (n / 26) % 26, n % 26].map { String(UnicodeScalar($0 + 97)!) }.joined()
        }
        let words = (0..<10_000).map(word)
        var probes = 0
        let ranked = KeyboardSpeechHints.ranked(base: [], words: words, uses: [:], today: 200,
                                                blocked: .init(), known: { _ in probes += 1; return true })
        XCTAssertEqual(probes, 1000)
        XCTAssertEqual(ranked.count, 100)
        XCTAssertEqual(ranked.first, words.last)
    }

    func testFiltersMalformedAndUnspokenTokens() {
        for word in ["", "ab", "1234", "a@b", "a.b", "a/b", "one two", "hahaha", "soooo", "foo\nbar",
                     "q#6f7", String(repeating: "ab", count: 40)] {
            XCTAssertFalse(KeyboardSpeechHints.isSpokenWord(word), word)
        }
        for word in ["windward", "o'brien", "árbol", "東京駅", "swift", "jojo"] {
            XCTAssertTrue(KeyboardSpeechHints.isSpokenWord(word), word)
        }
    }

    func testCountsOnlyLearnedWordsOnceADayAndErasesWithThem() async throws {
        settings.isEnabled = true
        var day = 300
        store.now = { TimeInterval(day * 86_400) }
        store.recordStood("driftrock")
        store.noteSpeechUse("driftrock")
        XCTAssertNil(defaults.data(forKey: countKey))
        store.recordExplicitKeep("moonquill")
        store.noteSpeechUse("moonquill")
        XCTAssertEqual(try values()["moonquill"]?.credits, 3)
        day += 30
        store.noteSpeechUse("moonquill")
        XCTAssertEqual(try values()["moonquill"]?.credits, 2.5)
        XCTAssertEqual(try values()["moonquill"]?.day, 330)
        day += 1
        journal.isEnabled = false
        store.noteSpeechUse("moonquill")
        let disabled = await settings.adding(to: [], language: "en", eligible: true)
        XCTAssertEqual(disabled, [])
        journal.isEnabled = true
        defaults.set(true, forKey: KeyboardIncognito.key)
        store.noteSpeechUse("moonquill")
        let incognito = await settings.adding(to: [], language: "en", eligible: true)
        XCTAssertEqual(incognito, [])
        XCTAssertEqual(try values()["moonquill"]?.day, 330)
        defaults.set(false, forKey: KeyboardIncognito.key)
        let protected = await settings.adding(to: [], language: "en", eligible: false)
        XCTAssertEqual(protected, [])
        TypingJournal.delete(in: nil, settings: journal)
        store.noteSpeechUse("moonquill")
        XCTAssertNil(defaults.data(forKey: countKey))
        XCTAssertTrue(store.words.isEmpty)
    }

    func testUsageBudgetKeepsRecentTermsAndDisablingClearsEveryLanguage() throws {
        settings.isEnabled = true
        let old = KeyboardSpeechHints.Use(day: 100, credits: 1)
        let recent = KeyboardSpeechHints.Use(day: 200, credits: 3)
        var entries = ["lowbay": old]
        for i in 1..<KeyboardSpeechHints.useLimit { entries["name\(i)"] = recent }
        defaults.set(try JSONEncoder().encode(entries), forKey: countKey)
        let learned = Set(entries.keys).union(["highbay"])
        settings.note("highbay", in: LearnedWordsStore.defaultsKey, today: 201, new: true, learned: learned)
        let bounded = try values()
        XCTAssertEqual(bounded.count, KeyboardSpeechHints.useLimit)
        XCTAssertNil(bounded["lowbay"])
        XCTAssertEqual(bounded["highbay"]?.credits, 3)
        let scoped = LearnedWordsStore.key(for: "es")
        settings.note("highbay", in: scoped, today: 201, new: false, learned: learned)
        XCTAssertNotNil(defaults.data(forKey: scoped + ".speechDays"))
        settings.isEnabled = false
        XCTAssertNil(defaults.data(forKey: countKey))
        XCTAssertNil(defaults.data(forKey: scoped + ".speechDays"))
    }

    func testCountsOnlyAfterTheNextWordInAnEligibleField() throws {
        store.learn("moonquill")
        settings.isEnabled = true
        let field = FixtureTextTarget()
        let engine = FullKeyboardEngine(suggestionExecution: .immediate, target: field,
                                        autocorrect: AutocorrectEngine(learnedWords: store))
        engine.journal = TypingJournal(directory: nil, settings: journal)
        engine.configureForField()
        engine.ownWordEnded("moonquill", before: "moonquill")
        engine.ownWordEnded("again", before: "different again")
        XCTAssertNil(defaults.data(forKey: countKey))
        field.textContentType = .oneTimeCode
        engine.ownWordEnded("moonquill", before: "moonquill")
        engine.ownWordEnded("again", before: "moonquill again")
        XCTAssertNil(defaults.data(forKey: countKey))
        field.textContentType = nil
        engine.ownWordEnded("moonquill", before: "moonquill")
        XCTAssertNil(defaults.data(forKey: countKey))
        engine.ownWordEnded("again", before: "moonquill again")
        XCTAssertEqual(try values()["moonquill"]?.credits, 1)
        settings.isEnabled = false
        XCTAssertNil(defaults.data(forKey: countKey))
        XCTAssertTrue(store.contains("moonquill"))
    }
}
