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

    func testUpdateOpensSymbolsAndNormalPracticeStillStartsAtLessonOne() throws {
        let previous = try XCTUnwrap(WhatsNew.release(forAppVersion: "1.0.0", build: 21))
        let current = try XCTUnwrap(WhatsNew.release(forAppVersion: "1.0.0", build: 22))
        XCTAssertEqual(previous.practiceLesson, .phonetic)
        XCTAssertEqual(current.id, "1.0.0+22")
        let settings = LanguageSettings(defaults: defaults)
        let normal = KeyboardPractice(settings: settings, keyboard: keyboard)
        XCTAssertEqual(normal.lesson, .phonetic)
        let shortcut = KeyboardPractice(settings: settings, keyboard: keyboard, startingAt: current.practiceLesson)
        XCTAssertEqual(shortcut.lesson, .flicks)
        XCTAssertEqual(shortcut.language, .english)
        XCTAssertEqual(shortcut.flickExample?.symbol, "3")
        XCTAssertTrue(shortcut.completed.isEmpty)
        WhatsNew.markSeen(previous, defaults: defaults)
        XCTAssertEqual(WhatsNew.decideAtLaunch(current, defaults: defaults, firstRun: false), current)
        WhatsNew.markSeen(current, defaults: defaults)
        XCTAssertNil(WhatsNew.decideAtLaunch(current, defaults: defaults, firstRun: false))
    }

    func testShortcutGuideAndSettingsAreTranslated() throws {
        let release = try XCTUnwrap(WhatsNew.release(forAppVersion: "1.0.0", build: 22))
        let keys = [
            "Show corner hints", "Hint position", "Type symbols", "Type “%@” with %@", "Type %@ with %@",
            "Numbers and symbols on English keys. Shortcuts work either way.",
            "Press and hold %@, then lift when “%@” is selected.",
            "Lift to type “%@”",
            "Or flick down on %@ and lift, like on iPad.",
            "To flick down like on iPad, turn on Key flicks in Keyboard.",
            "Hold Russian letters for variants like ё. Flick down for symbols.",
            "Flick down for symbols. You can also hold English keys.",
            "Show or hide hints in Keyboard → Placement.",
            "Practice Russian typing, symbols, swipes and dictation"
        ] + release.items.flatMap { [$0.title.key, $0.detail.key] }
        for locale in ["ru", "zh-Hans"] {
            let path = try XCTUnwrap(Bundle.main.path(forResource: locale, ofType: "lproj"))
            let translated = try XCTUnwrap(Bundle(path: path))
            for key in keys {
                XCTAssertNotEqual(translated.localizedString(forKey: key, value: key, table: nil), key, key)
            }
        }
    }

    private func press(_ letter: String, pull: CGFloat = 24, hold: Bool = false) throws {
        let engine = practice.engine
        let matched = practice.matched
        let gestures = practice.symbolGestures
        let key = try XCTUnwrap(engine.layout.key(.character(letter)))
        let down = CGPoint(x: key.frame.midX, y: key.frame.midY)
        let release = CGPoint(x: down.x, y: down.y + pull)
        engine.touchBegan(id: 1, at: down)
        if hold { XCTAssertTrue(engine.openAccentMenuIfEligible(forTouch: 1)) }
        if pull != 0 { engine.touchMoved(id: 1, to: release) }
        XCTAssertEqual(practice.matched, matched)
        XCTAssertEqual(practice.symbolGestures, gestures)
        engine.touchEnded(id: 1, at: release)
    }

    func testHoldingOrFlickingTheExampleCountsButTapsAndOtherKeysDoNot() throws {
        XCTAssertEqual(practice.flickExample?.letter, "e")
        XCTAssertEqual(practice.flickExample?.symbol, "3")
        try press("e", pull: 0)
        XCTAssertEqual(practice.text, "e")
        XCTAssertFalse(practice.matched)
        try press("w")
        XCTAssertEqual(practice.text, "e2")
        XCTAssertTrue(practice.completed.isEmpty)
        try press("e", pull: 0, hold: true)
        XCTAssertEqual(practice.text, "e23")
        XCTAssertTrue(practice.matched)
        XCTAssertEqual(practice.symbolGestures, [.hold])
        XCTAssertEqual(practice.completed, [.flicks])
        practice.start(.flicks)
        XCTAssertTrue(practice.symbolGestures.isEmpty)
        try press("e")
        XCTAssertEqual(practice.text, "3")
        XCTAssertTrue(practice.matched)
        XCTAssertEqual(practice.symbolGestures, [.flick])
        XCTAssertEqual(practice.completed, [.flicks])
        practice.start(.flicks)
        XCTAssertFalse(practice.matched)
        XCTAssertTrue(practice.text.isEmpty)
        XCTAssertEqual(practice.completed, [.flicks])
    }

    func testHiddenHintsKeepBothShortcutsAndRememberWhichOnesWorked() throws {
        keyboard.showEnglishCornerHints = false
        keyboard.keyHintsOnLeft = true
        start()
        let keys = PracticeKeys(practice: practice)
        XCTAssertFalse(keys.plane.showEnglishCornerHints)
        XCTAssertTrue(keys.plane.keyHintsOnLeft)
        try press("a", pull: 0, hold: true)
        XCTAssertEqual(practice.text, "@")
        XCTAssertFalse(practice.matched)
        XCTAssertTrue(practice.symbolGestures.isEmpty)
        try press("e")
        XCTAssertEqual(practice.symbolGestures, [.flick])
        try press("e", pull: 0, hold: true)
        XCTAssertEqual(practice.text, "@33")
        XCTAssertEqual(practice.symbolGestures, [.hold, .flick])
        practice.selectFlickLanguage(.russian)
        XCTAssertTrue(practice.symbolGestures.isEmpty)
        try press("ю")
        XCTAssertEqual(practice.symbolGestures, [.flick])
        XCTAssertFalse(keyboard.showEnglishCornerHints)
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
            try press("a", pull: 0, hold: true)
            XCTAssertEqual(practice.text, "@@")
            XCTAssertEqual(practice.symbolGestures, [.hold, .flick])
        }
        practice.selectFlickLanguage(.russian)
        XCTAssertEqual(practice.flickExample?.symbol, "—")
        practice.start(.phonetic)
        XCTAssertFalse(practice.showsNumberRow)
        XCTAssertFalse(practice.engine.showsNumberRow)
        XCTAssertTrue(keyboard.numberRow)
    }

    func testOrdinarySymbolEntryAndCanceledLongPressDoNotPassTheLesson() throws {
        let engine = practice.engine
        engine.typeSecondary("3", source: "practice")
        XCTAssertFalse(practice.matched)
        let key = try XCTUnwrap(engine.layout.key(.character("e")))
        let point = CGPoint(x: key.frame.midX, y: key.frame.midY)
        engine.touchBegan(id: 1, at: point)
        XCTAssertTrue(engine.openAccentMenuIfEligible(forTouch: 1))
        engine.touchCancelled(id: 1)
        engine.touchEnded(id: 1, at: point)
        XCTAssertEqual(practice.text, "3")
        XCTAssertFalse(practice.matched)
        XCTAssertTrue(practice.symbolGestures.isEmpty)
    }

    func testRolloverCommitsHeldHintOnlyOnce() throws {
        let engine = practice.engine
        let key = try XCTUnwrap(engine.layout.key(.character("e")))
        let point = CGPoint(x: key.frame.midX, y: key.frame.midY)
        engine.touchBegan(id: 1, at: point)
        XCTAssertTrue(engine.openAccentMenuIfEligible(forTouch: 1))
        engine.commitHeldRolloverTouches()
        XCTAssertTrue(practice.matched)
        XCTAssertEqual(practice.symbolGestures, [.hold])
        engine.touchEnded(id: 1, at: point)
        XCTAssertEqual(practice.text, "3")
    }
}

extension KeyFlickPracticeTests {
    func testPreviewFollowsTheFingerWithoutCommittingOrGivingCredit() throws {
        keyboard.showEnglishCornerHints = false
        start()
        let keys = PracticeKeys(practice: practice)
        let engine = practice.engine
        let frame = try XCTUnwrap(engine.layout.key(.character("e"))).frame
        let down = CGPoint(x: frame.midX, y: frame.midY)
        let pull = CGPoint(x: down.x, y: down.y + 24)
        engine.touchBegan(id: 1, at: down)
        XCTAssertNil(practice.symbolPreview)
        XCTAssertTrue(engine.openAccentMenuIfEligible(forTouch: 1))
        XCTAssertEqual(practice.symbolPreview, "3")
        XCTAssertTrue(practice.text.isEmpty)
        XCTAssertFalse(practice.matched)
        keys.plane.cancelAllTouches()
        XCTAssertNil(practice.symbolPreview)
        XCTAssertTrue(practice.symbolGestures.isEmpty)

        engine.touchBegan(id: 2, at: down)
        engine.touchMoved(id: 2, to: pull)
        XCTAssertEqual(practice.symbolPreview, "3")
        engine.touchMoved(id: 2, to: down)
        XCTAssertNil(practice.symbolPreview)
        engine.touchMoved(id: 2, to: pull)
        XCTAssertEqual(practice.symbolPreview, "3")
        XCTAssertTrue(practice.text.isEmpty)
        engine.touchEnded(id: 2, at: pull)
        XCTAssertNil(practice.symbolPreview)
        XCTAssertEqual(practice.text, "3")
        XCTAssertEqual(practice.symbolGestures, [.flick])
        XCTAssertFalse(keys.plane.showEnglishCornerHints)
    }

    func testEnglishHoldIsAvailableWhenFlicksAreOff() throws {
        keyboard.keyFlicks = false
        start()
        XCTAssertTrue(practice.showsKeys)
        try press("e", pull: 0, hold: true)
        XCTAssertTrue(practice.matched)
        XCTAssertEqual(practice.text, "3")
        XCTAssertEqual(practice.symbolGestures, [.hold])
        XCTAssertFalse(keyboard.keyFlicks)
    }

    func testButtonWorksWithoutEnablingFlicksOrVoiceOverGestures() throws {
        for enabled in [true, false] {
            keyboard.keyFlicks = enabled
            start()
            practice.setVoiceOver(enabled)
            XCTAssertFalse(practice.engine.flicksHints)
            XCTAssertEqual(practice.showsKeys, !practice.voiceOver)
            try press("e")
            XCTAssertFalse(practice.matched)
            practice.start(.flicks)
            practice.insertFlickExample()
            XCTAssertEqual(practice.text, "3")
            XCTAssertTrue(practice.symbolGestures.isEmpty)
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
