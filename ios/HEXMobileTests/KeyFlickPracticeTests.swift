@testable import HEX
import UIKit
import XCTest

@MainActor
final class KeyFlickPracticeTests: XCTestCase {
    private let suite = "zvukey.practice.flicks.\(UUID().uuidString)"
    private var defaults: UserDefaults!
    private var keyboard: FullKeyboardSettings!
    private var practice: KeyboardPractice!

    override func setUp() async throws {
        defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        keyboard = FullKeyboardSettings(defaults: defaults)
        start()
    }

    override func tearDown() async throws {
        defaults.removePersistentDomain(forName: suite)
    }

    private func start() {
        practice = KeyboardPractice(settings: LanguageSettings(defaults: defaults), keyboard: keyboard)
        practice.engine.width = 393
        practice.start(.flicks)
    }

    private func press(_ letter: String, pull: CGFloat = 24, hold: Bool = false) throws {
        let engine = practice.engine
        let key = try XCTUnwrap(engine.layout.key(.character(letter)))
        let down = CGPoint(x: key.frame.midX, y: key.frame.midY)
        let release = CGPoint(x: down.x, y: down.y + pull)
        engine.touchBegan(id: 1, at: down)
        if hold { XCTAssertTrue(engine.openAccentMenuIfEligible(forTouch: 1)) }
        if pull != 0 { engine.touchMoved(id: 1, to: release) }
        XCTAssertFalse(practice.matched)
        engine.touchEnded(id: 1, at: release)
    }

    func testOnlyFlickingTheExampleCountsEvenWhenAHoldTypesTheSameSymbol() throws {
        XCTAssertEqual(practice.flickExample?.letter, "e")
        XCTAssertEqual(practice.flickExample?.symbol, "3")
        try press("e", pull: 0)
        XCTAssertEqual(practice.text, "e")
        XCTAssertFalse(practice.matched)
        try press("e", pull: 0, hold: true)
        XCTAssertEqual(practice.text, "e3")
        XCTAssertFalse(practice.matched)
        try press("w")
        XCTAssertEqual(practice.text, "e32")
        XCTAssertTrue(practice.completed.isEmpty)
        try press("e")
        XCTAssertEqual(practice.text, "e323")
        XCTAssertTrue(practice.matched)
        XCTAssertEqual(practice.completed, [.flicks])
        practice.start(.flicks)
        XCTAssertFalse(practice.matched)
        XCTAssertTrue(practice.text.isEmpty)
        XCTAssertEqual(practice.completed, [.flicks])
    }

    func testRussianAndEnglishAreIsolatedFromSavedLayoutsAndFromEachOther() throws {
        let settings = LanguageSettings(defaults: defaults)
        settings.keyboardLanguages = [.spanish]
        settings.currentKeyboardLanguage = .spanish
        let before = defaults.persistentDomain(forName: suite) as NSDictionary?
        try press("e")
        practice.selectFlickLanguage(.russian)
        XCTAssertTrue(practice.text.isEmpty)
        XCTAssertFalse(practice.matched)
        XCTAssertEqual(practice.flickExample?.letter, "ю")
        XCTAssertEqual(practice.flickExample?.symbol, "—")
        try press("ю")
        XCTAssertEqual(practice.text, "—")
        XCTAssertTrue(practice.matched)
        practice.start(.flicks)
        XCTAssertEqual(practice.language, .russian)
        practice.selectFlickLanguage(.russianTranslit)
        XCTAssertEqual(practice.language, .russian)
        practice.selectFlickLanguage(.english)
        XCTAssertEqual(practice.language, .english)
        XCTAssertEqual(defaults.persistentDomain(forName: suite) as NSDictionary?, before)
        XCTAssertNil(practice.engine.typingLog)
        XCTAssertNil(practice.engine.journal)
    }

    func testNumberRowUsesANonDigitAndLeftSideHintsInBothOrientations() throws {
        keyboard.numberRow = true
        keyboard.keyHintsOnLeft = true
        start()
        let keys = PracticeKeys(practice: practice)
        for orientation in [KeyboardOrientation.portrait, .landscape] {
            practice.start(.flicks)
            keys.configure(orientation: orientation, language: .english, model: nil)
            XCTAssertTrue(keys.plane.keyHintsOnLeft)
            XCTAssertTrue(practice.showsNumberRow)
            XCTAssertEqual(practice.engine.layout.totalHeight, KeyboardLayout.height(for: orientation, numberRow: true))
            XCTAssertNil(practice.engine.layout.key(.character("e"))?.hint)
            XCTAssertEqual(practice.flickExample?.letter, "a")
            try press("a")
            XCTAssertEqual(practice.text, "@")
            XCTAssertTrue(practice.matched)
        }
        practice.selectFlickLanguage(.russian)
        XCTAssertEqual(practice.flickExample?.symbol, "—")
        practice.start(.phonetic)
        XCTAssertFalse(practice.showsNumberRow)
        XCTAssertFalse(practice.engine.showsNumberRow)
        XCTAssertTrue(keyboard.numberRow)
    }

    func testButtonWorksWithoutEnablingFlicksOrVoiceOverGestures() throws {
        for enabled in [true, false] {
            keyboard.keyFlicks = enabled
            start()
            practice.setVoiceOver(enabled)
            XCTAssertFalse(practice.engine.flicksHints)
            XCTAssertFalse(practice.showsKeys)
            try press("e")
            XCTAssertFalse(practice.matched)
            practice.start(.flicks)
            practice.insertFlickExample()
            XCTAssertEqual(practice.text, "3")
            XCTAssertTrue(practice.matched)
            practice.selectFlickLanguage(.russian)
            practice.insertFlickExample()
            XCTAssertEqual(practice.text, "—")
            XCTAssertTrue(practice.matched)
            practice.setVoiceOver(false)
            XCTAssertEqual(practice.engine.flicksHints, enabled)
            XCTAssertEqual(practice.showsKeys, enabled)
            XCTAssertEqual(keyboard.keyFlicks, enabled)
        }
    }

    func testVoiceOverCancelsAnUnfinishedPullWithoutHidingOtherPracticeKeyboards() throws {
        let frame = try XCTUnwrap(practice.engine.layout.key(.character("e"))).frame
        let down = CGPoint(x: frame.midX, y: frame.midY)
        let end = CGPoint(x: down.x, y: down.y + 24)
        practice.engine.touchBegan(id: 2, at: down)
        practice.engine.touchMoved(id: 2, to: end)
        practice.setVoiceOver(true)
        practice.engine.touchEnded(id: 2, at: end)
        XCTAssertFalse(practice.showsKeys)
        XCTAssertTrue(practice.text.isEmpty)
        XCTAssertTrue(practice.completed.isEmpty)
        practice.start(.combinations)
        XCTAssertTrue(practice.showsKeys)
        XCTAssertNil(PracticeFlickExample(layout: practice.engine.layout, language: .english))
        practice.start(.dictation)
        XCTAssertFalse(practice.showsKeys)
    }

    func testLeavingTheLessonCancelsPendingFlicksAndTheAlternativeDoesNothing() throws {
        let frame = try XCTUnwrap(practice.engine.layout.key(.character("e"))).frame
        let start = CGPoint(x: frame.midX, y: frame.midY)
        let end = CGPoint(x: start.x, y: start.y + 24)
        practice.engine.touchBegan(id: 2, at: start)
        practice.engine.touchMoved(id: 2, to: end)
        practice.start(.languages)
        practice.engine.touchEnded(id: 2, at: end)
        practice.selectFlickLanguage(.english)
        practice.insertFlickExample()
        XCTAssertNil(practice.flickExample)
        XCTAssertEqual(practice.language, .russian)
        XCTAssertTrue(practice.text.isEmpty)
        XCTAssertTrue(practice.completed.isEmpty)
    }
}
