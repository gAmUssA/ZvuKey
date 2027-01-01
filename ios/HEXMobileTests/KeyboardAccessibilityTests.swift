@testable import HEX
import UIKit
import XCTest

extension FullKeyboardEngineTests {
    private func accessibleKeys(_ plane: KeyboardKeyPlaneView) throws -> [UIAccessibilityElement] {
        try XCTUnwrap(plane.accessibilityElements as? [UIAccessibilityElement])
    }

    private func accessibleKey(_ name: String, on plane: KeyboardKeyPlaneView) throws -> UIAccessibilityElement {
        try XCTUnwrap(accessibleKeys(plane).first { $0.accessibilityLabel == name }, "Missing \(name)")
    }

    func testVoiceOverFollowsEveryVisibleRowWithoutDuplicatingOverlayControls() throws {
        for language in [KeyboardLanguage.english, .russian, .russianPhonetic, .russianTranslit] {
            smartField(language: language)
            engine.showsGlobe = true
            engine.showsEmoji = true
            for split in [false, true] {
                engine.width = split ? 951 : 393
                engine.posture = split ? .unfoldedWide : .phone
                for digits in [false, true] {
                    engine.showsNumberRow = digits
                    let plane = KeyboardKeyPlaneView(engine: engine)
                    XCTAssertFalse(plane.isAccessibilityElement)
                    let keys = try accessibleKeys(plane)
                    let rows = engine.layout.keys.filter { $0.kind != .globe && $0.kind != .hex }.sorted {
                        ($0.row, $0.frame.minX) < ($1.row, $1.frame.minX)
                    }
                    XCTAssertEqual(keys.count, rows.count)
                    XCTAssertFalse(keys.isEmpty)
                    for (element, key) in zip(keys, rows) {
                        XCTAssertTrue(element.accessibilityTraits.contains(.keyboardKey))
                        XCTAssertEqual(element.accessibilityFrameInContainerSpace, key.frame)
                        XCTAssertFalse(try XCTUnwrap(element.accessibilityLabel).isEmpty)
                        if case let .character(text) = key.kind {
                            XCTAssertEqual(element.accessibilityLabel, text)
                        }
                    }
                }
            }
        }
    }

    func testVoiceOverShiftAndCapsUpdateTheSameElementsAndTypeTheSpokenCase() throws {
        smartField(language: .russian)
        let plane = KeyboardKeyPlaneView(engine: engine)
        let shift = try accessibleKey("Shift", on: plane)
        let letter = try accessibleKey("й", on: plane)
        XCTAssertEqual(letter.accessibilityLanguage, "ru-RU")
        plane.spaceLabel = "English"
        XCTAssertEqual(try accessibleKey("Space", on: plane).accessibilityValue, "Русский")
        XCTAssertEqual(shift.accessibilityValue, "Off")
        XCTAssertTrue(shift.accessibilityActivate())
        XCTAssertTrue(try letter === accessibleKey("Й", on: plane))
        XCTAssertEqual(shift.accessibilityValue, "On")
        XCTAssertTrue(shift.accessibilityTraits.contains(.selected))
        XCTAssertTrue(letter.accessibilityActivate())
        XCTAssertEqual(letter.accessibilityLabel, "й")
        XCTAssertEqual(target.text, "Й")
        now += 1
        XCTAssertTrue(shift.accessibilityActivate())
        now += 0.1
        XCTAssertTrue(shift.accessibilityActivate())
        XCTAssertEqual(shift.accessibilityValue, "Caps Lock")
        XCTAssertTrue(letter.accessibilityActivate())
        XCTAssertTrue(letter.accessibilityActivate())
        XCTAssertEqual(target.text, "ЙЙЙ")
        XCTAssertTrue(try accessibleKey("Delete", on: plane).accessibilityActivate())
        XCTAssertEqual(target.text, "ЙЙ")
    }

    func testVoiceOverNumbersSymbolsSpaceAndReturnFollowTheField() throws {
        engine.showsEmoji = true
        var tappedEmoji = false
        engine.onEmojiKey = { tappedEmoji = true }
        let plane = KeyboardKeyPlaneView(engine: engine)
        plane.returnStyle = ReturnKeyStyle(.send)
        plane.returnIsEnabled = false
        let send = try accessibleKey("Send", on: plane)
        XCTAssertTrue(send.accessibilityTraits.contains(.notEnabled))
        XCTAssertFalse(send.accessibilityActivate())
        XCTAssertTrue(try accessibleKey("Emoji", on: plane).accessibilityActivate())
        XCTAssertTrue(tappedEmoji)
        XCTAssertTrue(try accessibleKey("Numbers", on: plane).accessibilityActivate())
        XCTAssertTrue(try accessibleKey("4", on: plane).accessibilityActivate())
        XCTAssertTrue(try accessibleKey("Symbols", on: plane).accessibilityActivate())
        XCTAssertTrue(try accessibleKey("=", on: plane).accessibilityActivate())
        XCTAssertTrue(try accessibleKey("Letters", on: plane).accessibilityActivate())
        let space = try accessibleKey("Space", on: plane)
        plane.spaceLabel = "English"
        XCTAssertEqual(space.accessibilityValue, "English")
        XCTAssertTrue(space.accessibilityActivate())
        plane.returnIsEnabled = true
        XCTAssertFalse(send.accessibilityActivate())
        XCTAssertTrue(try accessibleKey("Send", on: plane).accessibilityActivate())
        XCTAssertEqual(target.text, "4= \n")
    }

    func testVoiceOverTranslitSpeaksTheChangingHintAndHonorsLiteralFields() throws {
        smartField(language: .russianTranslit)
        let plane = KeyboardKeyPlaneView(engine: engine)
        let letter = try accessibleKey("h", on: plane)
        XCTAssertEqual(letter.accessibilityLanguage, "en-US")
        XCTAssertEqual(letter.accessibilityValue, "х")
        XCTAssertTrue(try accessibleKey("s", on: plane).accessibilityActivate())
        XCTAssertEqual(letter.accessibilityValue, "ш")
        XCTAssertTrue(letter.accessibilityActivate())
        XCTAssertEqual(target.text, "ш")
        target.keyboardType = .URL
        engine.configureForField()
        let literal = try accessibleKey("h", on: plane)
        XCTAssertNil(literal.accessibilityValue)
        XCTAssertTrue(literal.accessibilityActivate())
        XCTAssertEqual(target.text, "шh")
    }

    func testVoiceOverRejectsExpiredHiddenAndOverlappingKeyPresses() throws {
        let plane = KeyboardKeyPlaneView(engine: engine)
        let first = try accessibleKey("q", on: plane)
        plane.isHidden = true
        XCTAssertFalse(first.accessibilityActivate())
        plane.isHidden = false
        down(5, .character("e"))
        XCTAssertFalse(first.accessibilityActivate())
        engine.touchCancelled(id: 5)
        engine.width = 375
        XCTAssertFalse(first.accessibilityActivate())
        let resized = try accessibleKey("q", on: plane)
        engine.language = .russian
        XCTAssertFalse(resized.accessibilityActivate())
        XCTAssertTrue(target.text.isEmpty)
        XCTAssertTrue(try accessibleKey("й", on: plane).accessibilityActivate())
        XCTAssertEqual(target.text, "й")
        XCTAssertTrue(engine.touches.isEmpty)
    }

    func testVoiceOverOffersHeldLettersHintsAndShiftWithoutTouchGestures() throws {
        KeyboardHints.isEnabled = true
        smartField(language: .russian)
        let plane = KeyboardKeyPlaneView(engine: engine)
        func key(_ text: String) throws -> KeyboardAccessibilityKey {
            try XCTUnwrap(accessibleKey(text, on: plane) as? KeyboardAccessibilityKey)
        }
        let letter = try key("е")
        let shift = try key("Shift")
        let names = try XCTUnwrap(letter.accessibilityCustomActions).map(\.name)
        XCTAssertTrue(names.contains("ё"))
        XCTAssertFalse(names.contains("е"))
        XCTAssertTrue(letter.activate(.accent("ё")))
        XCTAssertTrue(try key("ь").activate(.accent("ъ")))
        XCTAssertTrue(shift.activate(.capsLock))
        XCTAssertFalse(shift.activate(.capsLock))
        XCTAssertFalse(letter.activate(.accent("ё")))
        XCTAssertTrue(letter.activate(.accent("Ё")))
        XCTAssertEqual(target.text, "ёъЁ")
        XCTAssertTrue(shift.accessibilityActivate())
        XCTAssertTrue(try key("й").activate(.secondary("1")))
        XCTAssertEqual(target.text, "ёъЁ1")
        target.textContentType = .oneTimeCode
        XCTAssertNil(letter.accessibilityCustomActions)
        XCTAssertFalse(letter.activate(.accent("ё")))
        target.textContentType = nil
        engine.language = .english
        XCTAssertFalse(letter.activate(.accent("ё")))
        plane.showEnglishCornerHints = false
        engine.flicksHints = false
        let english = try key("q")
        XCTAssertTrue(try XCTUnwrap(english.accessibilityCustomActions).map(\.name).contains("1"))
        XCTAssertTrue(english.activate(.secondary("1")))
        XCTAssertFalse(english.activate(.secondary("2")))
        XCTAssertEqual(target.text, "ёъЁ11")
    }

    func testVoiceOverSpaceChangesOnlyEnabledLanguagesAndRejectsModalOverlays() throws {
        let plane = KeyboardKeyPlaneView(engine: engine)
        let parent = UIView()
        parent.addSubview(plane)
        let space = try XCTUnwrap(accessibleKey("Space", on: plane) as? KeyboardAccessibilityKey)
        XCTAssertNil(space.accessibilityCustomActions)
        var steps: [Int] = []
        engine.onLanguageSwipe = { steps.append($0) }
        XCTAssertFalse(space.activate(.nextLanguage))
        engine.switchesLanguage = true
        XCTAssertEqual(space.accessibilityCustomActions?.map(\.name), ["Next language", "Previous language"])
        XCTAssertTrue(space.activate(.previousLanguage))
        XCTAssertTrue(space.activate(.nextLanguage))
        parent.accessibilityElementsHidden = true
        XCTAssertFalse(space.activate(.nextLanguage))
        XCTAssertFalse(space.accessibilityActivate())
        parent.accessibilityElementsHidden = false
        engine.switchesLanguage = false
        XCTAssertFalse(space.activate(.nextLanguage))
        XCTAssertTrue(space.accessibilityActivate())
        XCTAssertEqual(steps, [-1, 1])
        XCTAssertEqual(target.text, " ")
    }
}
