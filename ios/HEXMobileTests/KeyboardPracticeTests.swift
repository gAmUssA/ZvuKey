import UIKit
import XCTest
@testable import HEX

@MainActor
final class KeyboardPracticeTests: XCTestCase {
    private let suite = "zvukey.practice.\(UUID().uuidString)"
    private var defaults: UserDefaults!
    private var settings: LanguageSettings!
    private var practice: KeyboardPractice!

    override func setUp() async throws {
        defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        settings = LanguageSettings(defaults: defaults)
        practice = KeyboardPractice(settings: settings)
        practice.engine.width = 393
    }

    override func tearDown() async throws {
        defaults.removePersistentDomain(forName: suite)
    }

    private func type(_ text: String) throws {
        let engine = practice.engine
        for letter in text {
            let key = try XCTUnwrap(engine.layout.keys.first { key in
                if letter == " " { return key.kind == .space }
                return key.character != nil && engine.keycapLabel(for: key).lowercased() == String(letter)
            })
            let center = CGPoint(x: key.frame.midX, y: key.frame.midY)
            engine.touchBegan(id: 1, at: center)
            engine.touchEnded(id: 1, at: center)
        }
    }

    func testTryBothMapsWithoutSavingTextOrLayout() throws {
        settings.keyboardLanguages = [.spanish]
        settings.currentKeyboardLanguage = .spanish
        let original = defaults.persistentDomain(forName: suite) as NSDictionary?
        try type("привет")
        XCTAssertEqual(practice.text, "привет")
        XCTAssertTrue(practice.matched)
        practice.selectLayout(.yaverty)
        XCTAssertEqual(practice.text, "")
        XCTAssertFalse(practice.matched)
        try type("привет")
        XCTAssertEqual(practice.text, "привет")
        XCTAssertEqual(practice.completed, [.phonetic])
        XCTAssertTrue(practice.engine.incognito)
        XCTAssertNil(practice.engine.typingLog)
        XCTAssertNil(practice.engine.journal)
        XCTAssertEqual(defaults.persistentDomain(forName: suite) as NSDictionary?, original)
    }

    func testSwitchingPhoneticMapsRepaintsTheKeysBeforeTheNextTap() {
        let keys = PracticeKeys(practice: practice)
        keys.frame = CGRect(x: 0, y: 0, width: 393, height: practice.engine.layout.totalHeight)
        keys.configure(orientation: .portrait, language: practice.language, model: nil)
        keys.layoutIfNeeded()
        let layer = keys.plane.layer
        func displayedKeys() -> Data {
            // Capture the cached layer. Calling draw directly would hide a missing redraw.
            layer.displayIfNeeded()
            return UIGraphicsImageRenderer(bounds: layer.bounds).pngData { layer.render(in: $0.cgContext) }
        }

        let first = displayedKeys()
        practice.selectLayout(.yaverty)
        let second = displayedKeys()
        XCTAssertNotEqual(second, first)
        layer.setNeedsDisplay()
        XCTAssertEqual(displayedKeys(), second)
        practice.selectLayout(.own)
        XCTAssertEqual(displayedKeys(), first)
    }

    func testTranslitExamplesRequireRealTextAndKeepProgressOnlyForThisSession() throws {
        practice.start(.combinations)
        try type("shch")
        XCTAssertEqual(practice.text, "щ")
        XCTAssertFalse(practice.matched)
        try type("uka")
        XCTAssertEqual(practice.text, "щука")
        XCTAssertTrue(practice.matched)
        practice.start(.phrase)
        try type("ya lyublyu tebya")
        XCTAssertEqual(practice.text, "я люблю тебя")
        XCTAssertEqual(practice.completed, [.combinations, .phrase])
        let nextSession = KeyboardPractice(settings: settings)
        XCTAssertTrue(nextSession.completed.isEmpty)
        XCTAssertEqual(nextSession.text, "")
    }

    func testAccessibleKeysAnnounceTheirCurrentOutputAndAcceptTaps() throws {
        let keys = PracticeKeys(practice: practice)
        func key(_ letter: String) throws -> UIAccessibilityElement {
            let elements = try XCTUnwrap(keys.accessibilityElements as? [UIAccessibilityElement])
            return try XCTUnwrap(elements.first { $0.accessibilityIdentifier == "practice.key.\(letter)" })
        }
        keys.configure(orientation: .portrait, language: practice.language, model: nil)
        XCTAssertEqual(try key("п").accessibilityLabel, "п")
        XCTAssertNil(try key("п").accessibilityValue)
        XCTAssertTrue(try key("п").accessibilityActivate())
        XCTAssertEqual(practice.text, "п")

        practice.start(.combinations)
        keys.configure(orientation: .portrait, language: practice.language, model: nil)
        XCTAssertTrue(try key("s").accessibilityActivate())
        XCTAssertEqual(try key("h").accessibilityValue, "ш")
        XCTAssertTrue(try key("h").accessibilityActivate())
        XCTAssertEqual(practice.text, "ш")
        XCTAssertTrue(try key("c").accessibilityActivate())
        XCTAssertEqual(try key("h").accessibilityValue, "щ")
        XCTAssertTrue(try key("h").accessibilityActivate())
        XCTAssertEqual(practice.text, "щ")
    }

    func testSwipeNeedsARealGestureAndUsesTheBundledRussianModel() throws {
        let keyboard = FullKeyboardSettings(defaults: defaults)
        keyboard.keyHintsOnLeft = true
        keyboard.wordSuggestionPlacement = .right
        practice = KeyboardPractice(settings: settings, keyboard: keyboard)
        practice.engine.width = 393
        practice.start(.swipe)
        try type("shkola")
        XCTAssertEqual(practice.text, "школа")
        XCTAssertFalse(practice.matched)
        practice.start(.swipe)
        let keys = PracticeKeys(practice: practice)
        keys.configure(orientation: .portrait, language: practice.language, model: try XCTUnwrap(practice.swipeModel))
        let plane = keys.plane
        XCTAssertTrue(plane.keyHintsOnLeft)
        let path = SwipePath.through("shkola", keys: plane.engine.swipeKeys)
        let samples = path.map { TypingLogTouchSample(point: $0, timestamp: 0) }
        plane.began(id: 7, sample: try XCTUnwrap(samples.first))
        for sample in samples.dropFirst() { plane.moved(id: 7, sample: sample) }
        plane.ended(id: 7, sample: try XCTUnwrap(samples.last))
        XCTAssertEqual(practice.text, "школа")
        XCTAssertTrue(practice.matched)
        let other = try XCTUnwrap(practice.alternatives.first)
        XCTAssertEqual(practice.alternativeSlots[2], other)
        practice.engine.replaceSwipedWord(with: other)
        XCTAssertEqual(practice.text, other)
        XCTAssertFalse(practice.matched)
        XCTAssertTrue(practice.alternatives.contains("школа"))
        practice.engine.replaceSwipedWord(with: "школа")
        XCTAssertTrue(practice.matched)
        practice.start(.phrase)
        keys.configure(orientation: .landscape, language: practice.language, model: practice.swipeModel)
        XCTAssertNil(plane.swipe)
        XCTAssertEqual(practice.text, "")
    }

    func testSpaceTapDoesNotCountAsSwitching() throws {
        practice.start(.languages)
        try type(" ")
        XCTAssertFalse(practice.matched)
        let engine = practice.engine
        let frame = try XCTUnwrap(engine.layout.key(.space)).frame
        let start = CGPoint(x: frame.midX, y: frame.midY)
        let end = CGPoint(x: start.x - 55, y: start.y)
        engine.touchBegan(id: 2, at: start)
        engine.touchMoved(id: 2, to: end)
        engine.touchEnded(id: 2, at: end)
        XCTAssertEqual(engine.language, .english)
        XCTAssertTrue(practice.matched)
        practice.switchLanguage()
        XCTAssertEqual(engine.language, .russian)
        XCTAssertTrue(settings.keyboardLanguages.isEmpty)
    }

    func testSavingLayoutsKeepsEarlierOrderAndCurrentLanguage() {
        settings.keyboardLanguages = [.spanish, .english]
        settings.currentKeyboardLanguage = .spanish
        practice.start(.combinations)
        practice.selectLayout(.yaverty)
        XCTAssertEqual(practice.lesson, .combinations)
        XCTAssertFalse(practice.hasLayouts)
        practice.saveLayouts(automatic: .french)
        practice.saveLayouts(automatic: .french)
        XCTAssertTrue(practice.hasLayouts)
        XCTAssertEqual(settings.keyboardLanguages, [.spanish, .english, .russian, .russianPhonetic, .russianTranslit])
        XCTAssertEqual(settings.currentKeyboardLanguage, .spanish)
        XCTAssertEqual(settings.letterLayout(for: .russianPhonetic), .yaverty)
    }

    func testSavingFromAutomaticPreservesThatLanguage() {
        practice.saveLayouts(automatic: .french)
        XCTAssertEqual(settings.keyboardLanguages, [.french] + KeyboardPractice.featured)
    }

    func testSavingLayoutsKeepsTheDictationBarAndShowsHowToEnableLetterKeys() {
        let keyboard = FullKeyboardSettings(defaults: defaults)
        keyboard.isEnabled = false
        keyboard.swipeTyping = false
        practice.saveLayouts(automatic: .english)
        XCTAssertTrue(practice.hasLayouts)
        XCTAssertFalse(keyboard.isEnabled)
        XCTAssertFalse(keyboard.swipeTyping)
        XCTAssertTrue(practice.needsSetup(keyboardAdded: true, keyboard: keyboard))
        keyboard.isEnabled = true
        XCTAssertTrue(practice.needsSetup(keyboardAdded: nil, keyboard: keyboard))
        XCTAssertTrue(practice.needsSetup(keyboardAdded: false, keyboard: keyboard))
        XCTAssertFalse(practice.needsSetup(keyboardAdded: true, keyboard: keyboard))
        XCTAssertFalse(keyboard.swipeTyping)
    }

    func testDictationNeedsANewInsertionAndText() {
        practice.start(.dictation)
        practice.checkDictation(startID: "old", insertedID: "old", hasText: true)
        practice.checkDictation(startID: "old", insertedID: nil, hasText: true)
        practice.checkDictation(startID: "old", insertedID: "new", hasText: false)
        XCTAssertFalse(practice.matched)
        practice.checkDictation(startID: "old", insertedID: "new", hasText: true)
        XCTAssertTrue(practice.matched)
    }
}
