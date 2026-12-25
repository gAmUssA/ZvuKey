@testable import HEX
import XCTest

private struct FlickCase {
    let down: CGFloat
    var across: CGFloat = 0
    var back = false
    let text: String
}

private struct HintLayout {
    let language: KeyboardLanguage
    let letters: KeyboardLetterLayout
    let rows: [(String, String)]
}

/// iPhone key flicks: a short pull down types a letter's corner hint, and nothing else changes.
extension FullKeyboardEngineTests {
    private func hintKeyboard(
        _ language: KeyboardLanguage = .english, letters: KeyboardLetterLayout = .own, text: String = "",
        flicks: Bool = true
    ) throws -> (FixtureTextTarget, KeyboardKeyPlaneView) {
        KeyboardHints.isEnabled = true
        let (field, plane) = try swipeKeyboard(text, language: language)
        plane.engine.letterLayout = letters
        plane.engine.flicksHints = flicks
        plane.engine.rebuildLayout()
        return (field, plane)
    }

    /// A drag from `start` of a key (0 its top, 1 its bottom) by `dx`, `dy`, in 3 pt steps.
    private func pull(
        _ letter: String, _ down: CGFloat, across: CGFloat = 0, from share: CGFloat = 0.5, back: Bool = false,
        on plane: KeyboardKeyPlaneView
    ) throws {
        let key = try XCTUnwrap(plane.engine.layout.key(.character(letter)))
        let start = CGPoint(x: key.frame.midX, y: key.frame.minY + key.frame.height * share)
        let steps = max(1, Int(max(abs(down), abs(across)) / 3))
        var points = (0 ... steps).map { step -> CGPoint in
            let part = CGFloat(step) / CGFloat(steps)
            return CGPoint(x: start.x + across * part, y: start.y + down * part)
        }
        if back { points.append(start) }
        swipe(points: points, on: plane)
    }

    func testAShortPullTypesEachLayoutsHints() throws {
        let layouts: [HintLayout] = [
            HintLayout(language: .english, letters: .own, rows: [
                ("qwertyuiop", "1234567890"), ("asdfghjkl", "@#$%&-():"), ("zxcvbnm", "\"',.!?/")
            ]),
            HintLayout(language: .russian, letters: .own, rows: [
                ("йцукенгшщзх", "1234567890№"), ("фывапролджэ", "@#₽%&-():;+"), ("ячсмитьбю", "\"',.!?/…—")
            ]),
            HintLayout(language: .russianPhonetic, letters: .own, rows: [
                ("яшертыуиопэ", "1234567890№"), ("асдфгчйклжщ", "@#₽%&-():;+"), ("зхцвбнмью", "\"',.!?/…—")
            ]),
            HintLayout(language: .russianPhonetic, letters: .yaverty, rows: [
                ("явертыуиопш", "1234567890№"), ("асдфгхйклчщ", "@#₽%&-():;+"), ("зьцжбнмэю", "\"',.!?/…—")
            ])
        ]
        for item in layouts {
            for (face, hints) in item.rows {
                for (letter, hint) in zip(face, hints) {
                    let (field, plane) = try hintKeyboard(item.language, letters: item.letters)
                    field.smartQuotesType = .no
                    XCTAssertEqual(plane.engine.layout.key(.character(String(letter)))?.hint, String(hint))
                    try pull(String(letter), 24, from: 0.3, on: plane)
                    XCTAssertEqual(field.text, String(hint), "\(letter) in \(item.language)")
                }
            }
        }
    }

    func testTranslitHasNoHintsAndNoFlicks() throws {
        for flicks in [true, false] {
            let (field, plane) = try hintKeyboard(.russianTranslit, flicks: flicks)
            XCTAssertTrue(plane.engine.layout.keys.allSatisfy { $0.hint == nil })
            try pull("k", 22, from: 0.2, on: plane)
            XCTAssertEqual(field.text, "к")
        }
    }

    func testOnlyASteepPullLetGoInPlaceIsAFlick() throws {
        let cases: [FlickCase] = [
            FlickCase(down: 24, text: "3"), FlickCase(down: 24, across: 12, text: "3"),
            FlickCase(down: 24, across: -12, text: "3"), FlickCase(down: 12, text: "e"),
            FlickCase(down: 18, text: "e"), FlickCase(down: 24, back: true, text: "e"), FlickCase(down: -24, text: "e")
        ]
        for item in cases {
            let (field, plane) = try hintKeyboard()
            try pull("e", item.down, across: item.across, back: item.back, on: plane)
            XCTAssertEqual(field.text, item.text, "\(item)")
        }
        // 45° is no flick either way.
        for across: CGFloat in [22, -22] {
            let (field, plane) = try hintKeyboard()
            try pull("e", 22, across: across, on: plane)
            XCTAssertFalse(field.text.contains("3"))
        }
    }

    func testAnythingButAFlickTypesWhatItDidWithoutFlicks() throws {
        let drifts: [(CGFloat, CGFloat)] = [
            (0, 0), (6, 2), (10, 0), (14, 4), (18, 3), (12, 14), (0, 16), (22, 22)
        ]
        for (language, letters) in [(KeyboardLanguage.english, "qetyopadgjlzcbm"), (.russian, "йукеншхфвподжячмтю")] {
            for letter in letters.map(String.init) {
                for start: CGFloat in [0.15, 0.5, 0.85] {
                    for (down, across) in drifts {
                        let (field, plane) = try hintKeyboard(language)
                        let (off, plain) = try hintKeyboard(language, flicks: false)
                        try pull(letter, down, across: across, from: start, on: plane)
                        try pull(letter, down, across: across, from: start, on: plain)
                        XCTAssertEqual(field.text, off.text, "\(letter) from \(start) by \(across), \(down)")
                    }
                }
            }
        }
    }

    func testWordsThatStartDownwardStillSwipe() throws {
        let words: [(KeyboardLanguage, [String])] = [
            (.english, ["in", "um", "on", "ok", "tv", "ex", "up", "of", "own", "end", "the"]),
            (.russian, ["от", "он", "на", "ум", "ну", "как", "что", "для", "есть"])
        ]
        for (language, list) in words {
            for word in list {
                let typed = try [true, false].map { flicks -> String in
                    let (field, plane) = try hintKeyboard(language, flicks: flicks)
                    swipe(word, on: plane)
                    return field.text
                }
                XCTAssertEqual(typed[0], typed[1], word)
                XCTAssertTrue(typed[0].count > 1, "\(word) typed \(typed[0])")
            }
        }
    }

    func testRowThreeStillSlidesOntoTheSpaceBar() throws {
        for (text, letter) in [("hi", "n"), ("", "c"), ("да", "т")] {
            let (field, plane) = try hintKeyboard(letter == "т" ? .russian : .english, text: text)
            try pull(letter, 18, from: 0.9, on: plane)
            XCTAssertEqual(field.text, text + " ", "a thumb low on \(letter) means the space bar")
        }
        let (field, plane) = try hintKeyboard(text: "hi")
        try pull("n", 26, from: 0.3, on: plane)
        XCTAssertEqual(field.text, "hi?")
    }

    func testAFlickKeepsRolloverCapitalsAndCancellation() throws {
        let (field, plane) = try hintKeyboard()
        let key = try XCTUnwrap(plane.engine.layout.key(.character("e"))).frame
        let down = CGPoint(x: key.midX, y: key.midY)
        let low = CGPoint(x: key.midX, y: key.midY + 24)
        plane.began(id: 1, sample: sample(down))
        plane.moved(id: 1, sample: sample(low))
        XCTAssertEqual(plane.engine.flickPreview, "3")
        XCTAssertEqual(plane.engine.previewKey?.kind, .character("e"))
        plane.moved(id: 1, sample: sample(down))
        XCTAssertNil(plane.engine.flickPreview, "taken back, the letter shows again")
        plane.moved(id: 1, sample: sample(low))
        plane.cancelled(id: 1, sample: sample(low))
        XCTAssertEqual(field.text, "")

        plane.began(id: 2, sample: sample(down))
        plane.moved(id: 2, sample: sample(low))
        tap(.character("r"), on: plane)
        plane.ended(id: 2, sample: sample(low))
        XCTAssertEqual(field.text, "3r", "the next finger types the hint first, once")

        tap(.shift, on: plane)
        tap(.character("a"), on: plane)
        try pull("m", 24, from: 0.3, on: plane)
        XCTAssertEqual(field.text, "3rA/")
    }

    /// The callout, and what letting go in place types, of every Russian letter: as in build 12.
    func testRussianHoldsAreUnchangedByHints() throws {
        let layouts: [(KeyboardLanguage, KeyboardLetterLayout)] = [
            (.russian, .own), (.russianPhonetic, .own), (.russianPhonetic, .yaverty)
        ]
        for (language, letters) in layouts {
            for letter in language.letterRows(letters).joined().joined().map(String.init) {
                let held = try [true, false].map { hints -> (AccentMenu?, String) in
                    let (field, plane) = try hintKeyboard(language, letters: letters)
                    KeyboardHints.isEnabled = hints
                    plane.engine.rebuildLayout()
                    let key = try XCTUnwrap(plane.engine.layout.key(.character(letter)))
                    XCTAssertEqual(key.hint != nil, hints)
                    let point = CGPoint(x: key.frame.midX, y: key.frame.midY)
                    plane.engine.touchBegan(id: 1, at: point)
                    plane.engine.openAccentMenuIfEligible(forTouch: 1)
                    let menu = plane.engine.activeAccentMenu
                    plane.engine.touchEnded(id: 1, at: point)
                    return (menu, field.text)
                }
                XCTAssertEqual(held[0].0, held[1].0, letter)
                XCTAssertEqual(held[0].1, letter)
                XCTAssertEqual(held[1].1, letter)
                if let own = ["е": "ё", "ь": "ъ"][letter] {
                    XCTAssertTrue(try XCTUnwrap(held[0].0).options.contains(own))
                }
            }
        }
    }

    func testKeyFlicksOffHidesRussianHintsAndKeepsEnglishHolds() throws {
        defer { KeyboardFlicks.isEnabled = true }
        KeyboardFlicks.isEnabled = false
        let (_, russian) = try hintKeyboard(.russian, flicks: false)
        XCTAssertTrue(russian.engine.layout.keys.allSatisfy { $0.hint == nil })
        let (_, english) = try hintKeyboard(flicks: false)
        XCTAssertEqual(english.engine.layout.key(.character("e"))?.hint, "3")
    }

    func testAPullOntoDeleteIsAFlickOnlyWithoutSlideToDelete() throws {
        for (slides, text) in [(false, ":"), (true, "")] {
            let (field, plane) = try hintKeyboard()
            plane.slideToDelete = slides
            let delete = try XCTUnwrap(plane.engine.layout.key(.delete)).frame
            let letter = try XCTUnwrap(plane.engine.layout.key(.character("l"))).frame
            let down = CGPoint(x: letter.midX, y: letter.maxY - 2)
            swipe(points: [down, CGPoint(x: max(down.x, delete.minX + 2), y: delete.minY + 12)], on: plane)
            XCTAssertEqual(field.text, text)
        }
    }

    func testNumberRowAndSplitKeys() throws {
        let (field, plane) = try hintKeyboard()
        plane.engine.showsNumberRow = true
        try pull("e", 24, from: 0.3, on: plane)
        XCTAssertFalse(field.text.contains("3"), "row 1 has no hints under the number row")

        let split = try hintKeyboard()
        split.1.engine.width = 951
        split.1.engine.posture = .unfoldedWide
        let copies = split.1.engine.layout.keys.filter { $0.character == "g" }
        XCTAssertEqual(copies.count, 2)
        for copy in copies {
            let down = CGPoint(x: copy.frame.midX, y: copy.frame.midY)
            swipe(points: [down, CGPoint(x: down.x, y: down.y + 24)], on: split.1)
        }
        XCTAssertEqual(split.0.text, "&&")
    }

    /// The switch reaches an open keyboard, its engine and its key hints together.
    func testTheSettingTurnsHintFlicksOnAndOff() {
        let settings = FullKeyboardSettings()
        let saved = settings.keyFlicks
        defer {
            settings.keyFlicks = saved
            KeyboardFlicks.isEnabled = saved
        }
        let view = FullKeyboardView(model: KeyboardViewModel(), target: FixtureTextTarget())
        for enabled in [false, true] {
            settings.keyFlicks = enabled
            view.syncSettings()
            XCTAssertEqual(view.engine.flicksHints, enabled && !UIAccessibility.isVoiceOverRunning)
            XCTAssertEqual(KeyboardFlicks.isEnabled, enabled)
        }
    }

    func testVoiceOverTurnsHintFlicksOff() {
        let view = FullKeyboardView(model: KeyboardViewModel(), target: FixtureTextTarget())
        view.syncSwipeTyping(voiceOver: true)
        XCTAssertFalse(view.engine.flicksHints)
        view.syncSwipeTyping(voiceOver: false)
        XCTAssertEqual(view.engine.flicksHints, FullKeyboardSettings().keyFlicks)
    }
}
