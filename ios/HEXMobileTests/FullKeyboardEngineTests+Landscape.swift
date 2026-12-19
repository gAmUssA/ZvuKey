import XCTest
@testable import HEX

extension FullKeyboardEngineTests {
    func testLandscapeIsOptInAndIndependentOfDuoAndNumberPad() {
        let options = FullKeyboardSettings(defaults: defaults)
        XCTAssertFalse(options.splitInLandscape)
        options.applyLaunchArguments(["--split-landscape", "on"])
        XCTAssertTrue(FullKeyboardSettings(defaults: defaults).splitInLandscape)
        XCTAssertFalse(options.joinsKeyboardWhenUnfolded)
        XCTAssertFalse(KeyboardLayout(width: 402, splitInLandscape: true).isSplit)
        XCTAssertFalse(KeyboardLayout(width: 874, orientation: .landscape).isSplit)
        XCTAssertFalse(KeyboardLayout(width: 460, orientation: .landscape, splitInLandscape: true).isSplit)
        for field in [KeyboardFieldKind.numberPad, .decimalPad] {
            let layout = KeyboardLayout(width: 874, orientation: .landscape, field: field, splitInLandscape: true)
            XCTAssertFalse(layout.isSplit)
        }
        for pad in [KeyboardPadPlacement.floating, .docked(.medium)] {
            let layout = KeyboardLayout(width: 1024, orientation: .landscape, pad: pad, splitInLandscape: true)
            XCTAssertFalse(layout.isSplit)
        }
        options.applyLaunchArguments(["--split-landscape", "off"])
        XCTAssertFalse(options.splitInLandscape)
        XCTAssertTrue(KeyboardLayout(width: 801, posture: .unfoldedWide, windowInset: 75).isSplit)
    }

    func testSplitRussianRowsAndTwoSpaceBarsTypeInOneField() throws {
        engine.width = 874
        engine.orientation = .landscape
        engine.language = .russian
        engine.showsGlobe = true
        engine.showsEmoji = true
        engine.splitInLandscape = true
        let layout = engine.layout
        let split = try XCTUnwrap(layout.split)
        XCTAssertTrue(split.isLandscapePhone)
        XCTAssertEqual(layout.liveColumn.lowerBound, layout.metrics.side)
        XCTAssertEqual(layout.liveColumn.upperBound, layout.width - layout.metrics.side)
        XCTAssertEqual(layout.stripBarFrame.width, layout.width)
        for (row, pair) in [("йцуке", "нгшщзх"), ("фывап", "ролджэ"), ("ячсм", "итьбю")].enumerated() {
            let letters = layout.keys.filter { $0.row == row }
            XCTAssertEqual(letters.filter { $0.frame.midX < split.middle }.compactMap(\.character).joined(), pair.0)
            XCTAssertEqual(letters.filter { $0.frame.midX > split.middle }.compactMap(\.character).joined(), pair.1)
        }
        XCTAssertEqual(layout.keys.filter { $0.row == 3 }.map(\.kind),
                       [.layerSwitch(.numbers), .globe, .emoji, .space, .space, .returnKey])
        let spaces = layout.keys.filter { $0.kind == .space }
        for (id, space) in spaces.enumerated() {
            type("да")
            let point = CGPoint(x: space.frame.midX, y: space.frame.midY)
            engine.touchBegan(id: id, at: point)
            engine.touchEnded(id: id, at: point)
        }
        XCTAssertEqual(target.text, "да да ")
        engine.orientation = .portrait
        XCTAssertFalse(engine.layout.isSplit)
        XCTAssertEqual(engine.layout.keys.filter { $0.kind == .space }.count, 1)
        engine.orientation = .landscape
        XCTAssertTrue(engine.layout.isSplit)
        engine.splitInLandscape = false
        XCTAssertFalse(engine.layout.isSplit)
    }

    func testLanguageSwipesWorkFromBothHalves() throws {
        let settings = LanguageSettings(defaults: defaults)
        settings.keyboardLanguages = [.english, .russian, .russianPhonetic]
        let view = FullKeyboardView(model: KeyboardViewModel(), target: target)
        view.languageSettings = settings
        view.orientationOverride = .landscape
        view.frame = CGRect(x: 0, y: 0, width: 874, height: KeyboardLayout.height(for: .landscape))
        view.layoutIfNeeded()
        view.engine.splitInLandscape = true
        for (index, expected) in [KeyboardLanguage.russian, .russianPhonetic].enumerated() {
            let spaces = view.engine.layout.keys.filter { $0.kind == .space }
            let space = try XCTUnwrap(spaces.dropFirst(index).first).frame
            let down = CGPoint(x: space.midX, y: space.midY)
            let release = CGPoint(x: space.midX - 60, y: space.midY)
            view.plane.began(id: index, sample: sample(down))
            view.plane.moved(id: index, sample: sample(release))
            view.plane.ended(id: index, sample: sample(release))
            XCTAssertEqual(view.engine.language, expected)
            XCTAssertTrue(view.engine.layout.isSplit)
            XCTAssertEqual(target.text, "")
        }
    }

    func testLandscapeSplitFitsLayersFieldsAndPhoneticLayouts() throws {
        let choices: [(KeyboardLanguage, KeyboardLetterLayout?)] = [
            (.english, nil), (.english, .dvorak), (.russian, nil),
            (.russianPhonetic, nil), (.russianPhonetic, .yaverty)
        ]
        let devices: [(CGFloat, CGFloat)] = [(667, 0), (812, 50), (956, 62)]
        for (width, inset) in devices {
            let size: KeyboardPhoneSize = width == 667 ? .homeButton : .regular
            for (language, letters) in choices {
                for field in [KeyboardFieldKind.text, .email, .url, .webSearch] {
                    for layer in [KeyboardLayer.letters, .numbers, .symbols] {
                        let layout = KeyboardLayout(
                            width: width, orientation: .landscape, layer: layer, field: field,
                            showsGlobe: true, showsEmoji: true, horizontalInset: inset, language: language,
                            letters: letters, phoneSize: size, numberRow: true,
                            splitInLandscape: true, dvorakPunctuation: true
                        )
                        let split = try XCTUnwrap(layout.split)
                        XCTAssertEqual(layout.keys.filter { $0.kind == .space }.count, 2)
                        for key in layout.keys where key.kind != .hex {
                            let point = CGPoint(x: key.frame.midX, y: key.frame.midY)
                            XCTAssertEqual(layout.hitTest(point)?.kind, key.kind)
                            XCTAssertNil(layout.hitTest(CGPoint(x: split.middle, y: point.y)))
                            XCTAssertGreaterThan(key.frame.width, 20)
                            XCTAssertGreaterThanOrEqual(key.frame.minX, inset - 0.01)
                            XCTAssertLessThanOrEqual(key.frame.maxX, width - inset + 0.01)
                            XCTAssertEqual(layout.joinedForSwipe(point).x, layout.unsplitX(point.x), accuracy: 0.01)
                        }
                        if layer == .letters && letters != .dvorak {
                            let actual = layout.keys.filter { (0...2).contains($0.row) }.compactMap(\.character)
                            let rows = KeyboardLayout.characterRows(
                                for: layer, language: language, letters: layout.letters
                            )
                            XCTAssertEqual(actual, rows.flatMap { $0 })
                        }
                    }
                }
            }
        }
    }
}
