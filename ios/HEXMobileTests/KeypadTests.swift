@testable import HEX
import XCTest

/// The number pad an ordinary field opens from its 123 page, and a pad in each half of the
/// split keyboard (`KeyboardNumberPad`).
extension FullKeyboardEngineTests {
    private func rows(_ layout: KeyboardLayout, in range: ClosedRange<CGFloat>? = nil) -> [[KeyKind]] {
        (0 ... 3).map { row in
            layout.keys
                .filter { $0.row == row && (range?.contains($0.frame.midX) ?? true) }
                .sorted { $0.frame.minX < $1.frame.minX }
                .map(\.kind)
        }
    }

    private func digits(_ text: String) -> [KeyKind] { text.map { .character(String($0)) } }

    private func openKeypad() {
        tap(.layerSwitch(.numbers))
        tap(.layerSwitch(.keypad))
    }

    private func press(_ key: KeyboardKey, id: Int) {
        let point = CGPoint(x: key.frame.midX, y: key.frame.midY)
        engine.touchBegan(id: id, at: point)
        engine.touchEnded(id: id, at: point)
    }

    private func useWideDuo(bothSides: Bool) {
        engine.width = 951
        engine.posture = .unfoldedWide
        engine.keypadOnBothSides = bothSides
    }

    func testTheKeypadOpensStaysAndGoesBackToTheSameLetters() {
        KeyboardNumberPad.separator = ","
        defer { KeyboardNumberPad.separator = KeyboardNumberPad.decimalSeparator() }
        let layouts: [(KeyboardLanguage, KeyboardLetterLayout)] = [(.english, .dvorak), (.russianPhonetic, .yaverty)]
        for (language, letters) in layouts {
            smartField(language: language)
            engine.letterLayout = letters
            let before = engine.layout.keys
            XCTAssertNil(engine.layout.key(.layerSwitch(.keypad)), "the letters page is unchanged")
            openKeypad()
            XCTAssertTrue(engine.layout.isTextKeypad)
            XCTAssertEqual(rows(engine.layout), [
                digits("123") + [.delete], digits("456") + [.space], digits("789") + [.character("-")],
                [.layerSwitch(.letters), .character("0"), .character(","), .returnKey]
            ])
            for digit in "12" { tap(.character(String(digit))) }
            tap(.character(","))
            tap(.character("5"))
            tap(.space)
            tap(.character("-"))
            tap(.character("7"))
            tap(.delete)
            tap(.returnKey)
            XCTAssertEqual(target.text, "12,5 -\n")
            XCTAssertTrue(engine.layout.isTextKeypad, "space and return leave the pad up")
            tap(.layerSwitch(.letters))
            XCTAssertEqual(engine.layout.keys, before)
        }
    }

    func testAnotherFieldStartsOnItsOwnPage() {
        openKeypad()
        XCTAssertEqual(engine.layout.layer, .keypad)
        for (type, layer) in [(UIKeyboardType.default, KeyboardLayer.letters), (.numbersAndPunctuation, .numbers)] {
            target.keyboardType = type
            engine.configureForField()
            XCTAssertEqual(engine.layout.layer, layer)
            XCTAssertFalse(engine.layout.isNumberPad)
        }
        target.keyboardType = .decimalPad
        engine.configureForField()
        XCTAssertTrue(engine.layout.isNumberPad)
        XCTAssertFalse(engine.layout.isTextKeypad)
        XCTAssertNil(engine.layout.key(.layerSwitch(.letters)), "a number field has no way to letters")
        XCTAssertNil(engine.layout.key(.returnKey))
    }

    func testOnlyOrdinaryFieldsOnAPhoneOfferTheKeypad() {
        for layer in [KeyboardLayer.numbers, .symbols] {
            for field in [KeyboardFieldKind.text, .webSearch] {
                XCTAssertNotNil(KeyboardLayout(width: 393, layer: layer, field: field).key(.layerSwitch(.keypad)))
                let wide = KeyboardLayout(width: 951, layer: layer, field: field, posture: .unfoldedWide)
                XCTAssertEqual(wide.keys.filter { $0.kind == .layerSwitch(.keypad) }.count, 1)
            }
            for field in [KeyboardFieldKind.url, .email, .numberPad, .decimalPad] {
                XCTAssertNil(KeyboardLayout(width: 393, layer: layer, field: field).key(.layerSwitch(.keypad)))
            }
            for pad in [KeyboardPadPlacement.floating, .docked(.mini)] {
                XCTAssertNil(KeyboardLayout(width: 744, layer: layer, pad: pad).key(.layerSwitch(.keypad)))
            }
        }
        let turned = KeyboardLayout(
            width: 874, orientation: .landscape, layer: .numbers, showsEmoji: true, splitInLandscape: true
        )
        XCTAssertTrue(turned.isSplit)
        XCTAssertNotNil(turned.key(.layerSwitch(.keypad)))
    }

    /// The pad comes up under the finger that opened it: a small move there types nothing.
    func testOpeningAndClosingWithAMovingFingerTypesNothing() throws {
        tap(.layerSwitch(.numbers))
        for next in [KeyboardLayer.keypad, .letters] {
            let key = try XCTUnwrap(engine.layout.key(.layerSwitch(next))).frame
            engine.touchBegan(id: 1, at: CGPoint(x: key.midX, y: key.midY))
            for step in 1 ... 5 {
                engine.touchMoved(id: 1, to: CGPoint(x: key.midX + 3 * CGFloat(step), y: key.midY - 3 * CGFloat(step)))
            }
            engine.touchEnded(id: 1, at: CGPoint(x: key.midX + 15, y: key.midY - 15))
            XCTAssertEqual(engine.layout.layer, next)
            XCTAssertEqual(target.text, "")
        }
    }

    func testEachHalfHoldsAWholePadInPhoneOrder() throws {
        for type in [UIKeyboardType.numberPad, .decimalPad, .default] {
            for (width, inset) in [(CGFloat(951), CGFloat(0)), (801, 75)] {
                target.keyboardType = type
                engine.configureForField()
                engine.windowInset = inset
                useWideDuo(bothSides: true)
                engine.width = width
                engine.showsGlobe = true
                if type == .default { openKeypad() }
                let layout = engine.layout
                let left = rows(layout, in: 0 ... width / 2)
                let right = rows(layout, in: width / 2 ... width)
                XCTAssertEqual(left.map { $0.filter { $0 != .globe } }, right, "the same keys in the same order")
                XCTAssertEqual(right.prefix(3).map { Array($0.prefix(3)) }, ["123", "456", "789"].map(digits))
                XCTAssertEqual(layout.keys.filter { $0.kind == .globe }.count, 1, "iOS's button covers one key")
                let middle = CGPoint(x: width / 2, y: layout.touchAreaFrame.midY)
                XCTAssertNil(layout.hitTest(middle), "the middle is no key's")
                let pads = layout.keys.filter { $0.row >= 0 }
                for (index, key) in pads.enumerated() {
                    XCTAssertTrue(CGRect(x: 0, y: 0, width: width, height: layout.totalHeight).contains(key.frame))
                    XCTAssertGreaterThan(key.frame.width, key.kind == .layerSwitch(.letters) ? 50 : 25)
                    for other in pads.dropFirst(index + 1) {
                        XCTAssertTrue(key.hitFrame.insetBy(dx: 0.01, dy: 0.01).intersection(other.hitFrame).isNull)
                    }
                }
                tearDownKeypad()
            }
        }
    }

    private func tearDownKeypad() {
        engine.keypadOnBothSides = false
        engine.showsGlobe = false
        engine.windowInset = 0
        engine.posture = .phone
        engine.width = 393
    }

    /// Off (the default), and wherever the keyboard isn't split, a number field is as it was.
    func testBothSidesChangesOnlyTheSplitKeyboard() {
        XCTAssertFalse(FullKeyboardSettings(defaults: defaults).keypadOnBothSides)
        XCTAssertFalse(FullKeyboardSettings(defaults: nil).keypadOnBothSides, "without the App Group")
        let postures: [(CGFloat, KeyboardPosture, KeyboardOrientation, Bool)] = [
            (393, .phone, .portrait, false), (874, .phone, .landscape, false), (466, .cover, .portrait, false),
            (669, .unfoldedTall, .portrait, false), (951, .unfoldedWide, .portrait, true)
        ]
        for (width, posture, orientation, joins) in postures {
            for field in [KeyboardFieldKind.numberPad, .decimalPad] {
                let pads = [false, true].map {
                    KeyboardLayout(
                        width: width, orientation: orientation, layer: .numbers, field: field, posture: posture,
                        joinsUnfoldedKeyboard: joins, keypadOnBothSides: $0
                    ).keys
                }
                XCTAssertEqual(pads[0], pads[1], "\(posture)")
            }
        }
        let one = KeyboardLayout(width: 951, layer: .numbers, field: .numberPad, posture: .unfoldedWide)
        XCTAssertEqual(one.keys.filter { $0.kind == .character("5") }.count, 1)
    }

    func testTheSameDigitOnBothPadsTypesOncePerFinger() throws {
        target.keyboardType = .numberPad
        engine.configureForField()
        useWideDuo(bothSides: true)
        let fives = engine.layout.keys.filter { $0.kind == .character("5") }
        XCTAssertEqual(fives.count, 2)
        for (id, key) in fives.enumerated() {
            engine.touchBegan(id: id, at: CGPoint(x: key.frame.midX, y: key.frame.midY))
        }
        for (id, key) in fives.enumerated() {
            engine.touchEnded(id: id, at: CGPoint(x: key.frame.midX, y: key.frame.midY))
        }
        XCTAssertEqual(target.text, "55")
        engine.layout.keys.filter { $0.kind == .delete }.enumerated().forEach { press($1, id: $0) }
        XCTAssertEqual(target.text, "")
    }

    func testFoldingKeepsThePadAndTypesAHeldDigitOnce() throws {
        useWideDuo(bothSides: true)
        openKeypad()
        let key = try XCTUnwrap(engine.layout.keys.last { $0.kind == .character("8") }).frame
        engine.touchBegan(id: 1, at: CGPoint(x: key.midX, y: key.midY))
        engine.performBatchUpdates {
            engine.posture = .cover
            engine.width = 466
        }
        XCTAssertTrue(engine.layout.isTextKeypad)
        XCTAssertEqual(engine.layout.keys.filter { $0.kind == .character("8") }.count, 1)
        engine.touchEnded(id: 1, at: CGPoint(x: key.midX, y: key.midY))
        XCTAssertEqual(target.text, "8")
        tap(.character("9"))
        engine.posture = .unfoldedWide
        engine.width = 951
        XCTAssertEqual(engine.layout.keys.filter { $0.kind == .character("8") }.count, 2)
        XCTAssertEqual(target.text, "89")
    }

    func testVoiceOverReadsEachPadInOrderAndItsKeysType() throws {
        useWideDuo(bothSides: true)
        let plane = KeyboardKeyPlaneView(engine: engine)
        let letters = try XCTUnwrap(plane.accessibilityElements as? [UIAccessibilityElement])
        let numbers = try XCTUnwrap(letters.first { $0.accessibilityLabel == "Numbers" })
        XCTAssertTrue(numbers.accessibilityActivate())
        XCTAssertEqual(engine.layout.layer, .numbers)
        let digits = try XCTUnwrap(plane.accessibilityElements as? [UIAccessibilityElement])
        XCTAssertTrue(try XCTUnwrap(digits.first { $0.accessibilityLabel == "Keypad" }).accessibilityActivate())
        XCTAssertFalse(numbers.accessibilityActivate())
        let keys = try XCTUnwrap(plane.accessibilityElements as? [KeyboardAccessibilityKey])
        let labels = keys.compactMap(\.accessibilityLabel)
        let half = labels.count / 2
        XCTAssertEqual(Array(labels.prefix(half)), Array(labels.suffix(half)))
        XCTAssertEqual(Array(labels.prefix(8)), ["1", "2", "3", "Delete", "4", "5", "6", "Space"])
        XCTAssertTrue(keys[0].accessibilityActivate())
        XCTAssertTrue(keys[half + 1].accessibilityActivate())
        XCTAssertEqual(target.text, "12")
        XCTAssertTrue(keys[3].accessibilityActivate())
        XCTAssertEqual(target.text, "1")
        XCTAssertTrue(try XCTUnwrap(keys.first { $0.accessibilityLabel == "Letters" }).accessibilityActivate())
        let returned = try XCTUnwrap(plane.accessibilityElements as? [UIAccessibilityElement])
        XCTAssertFalse(keys[0].accessibilityActivate())
        XCTAssertTrue(try XCTUnwrap(returned.first { $0.accessibilityLabel == "q" }).accessibilityActivate())
        XCTAssertEqual(target.text, "1q")
        XCTAssertEqual(engine.layout.layer, .letters)
    }
}
