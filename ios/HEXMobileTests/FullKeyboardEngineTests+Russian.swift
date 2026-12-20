import UIKit
import XCTest
@testable import HEX

extension FullKeyboardEngineTests {
    func testPhoneticKeysShowAndTypeOnlyTheirCyrillicLetter() throws {
        engine.language = .russianPhonetic
        for variant in [KeyboardLetterLayout.own, .yaverty] {
            engine.letterLayout = variant
            let keys = engine.layout.keys.filter { $0.character != nil }
            let letters = KeyboardLanguage.russianPhonetic.letterRows(variant).joined().joined()
            XCTAssertEqual(keys.map { engine.keycapLabel(for: $0) }.joined(), letters)
            XCTAssertTrue(engine.translitHints.isEmpty)
            for key in keys {
                XCTAssertNil(key.hint)
                XCTAssertNil(engine.russianOutput(for: key, translitHints: ["в": "ж"]))
            }
            tap(.shift)
            XCTAssertEqual(keys.map { engine.keycapLabel(for: $0) }.joined(), letters.uppercased())
            for letter in "Привет" {
                let key = try XCTUnwrap(keys.first { engine.keycapLabel(for: $0) == String(letter) })
                XCTAssertEqual(engine.displayLabel(for: key), String(letter))
                tap(key.kind)
                XCTAssertTrue(target.text.hasSuffix(String(letter)))
            }
            XCTAssertTrue(target.text.hasSuffix("Привет"))
            tap(.space)
        }
        engine.language = .russian
        let key = try XCTUnwrap(engine.layout.key(.character("й")))
        XCTAssertEqual(engine.keycapLabel(for: key), "й")
        XCTAssertNil(engine.russianOutput(for: key, translitHints: [:]))
    }

    func testRussianPhoneticKeyRowsAndHolds() throws {
        let phonetic = try XCTUnwrap(KeyboardLanguage(rawValue: "ru-phonetic"))
        let yaverty = try XCTUnwrap(KeyboardLetterLayout(rawValue: "yaverty"))
        let alphabet = Set("абвгдеёжзийклмнопрстуфхцчшщъыьэюя".map(String.init))
        XCTAssertEqual(phonetic.letterLayouts, [.own, yaverty])
        XCTAssertEqual(phonetic.offered(.qwerty), .own)
        XCTAssertEqual(KeyboardLanguage.russian.offered(yaverty), .own)
        XCTAssertEqual(phonetic.letterHolds, KeyboardLanguage.russian.letterHolds)
        XCTAssertEqual(phonetic.symbolHolds["#"], ["#", "№"])
        for (letters, expected) in [
            (KeyboardLetterLayout.own, ["яшертыуиопэ", "асдфгчйклжщ", "зхцвбнмью"]),
            (yaverty, ["явертыуиопш", "асдфгхйклчщ", "зьцжбнмэю"])
        ] {
            let rows = phonetic.letterRows(letters)
            XCTAssertEqual(rows.map { $0.joined() }, expected)
            XCTAssertEqual(Set(rows.flatMap { $0 }).union(["ё", "ъ"]), alphabet)
            for (base, held) in [("е", "ё"), ("ь", "ъ")] {
                let options = try XCTUnwrap(AccentCatalog.options(for: base, uppercase: true, language: phonetic))
                XCTAssertEqual(options.prefix(2), [base.uppercased(), held.uppercased()])
            }
            for width: CGFloat in [320, 375, 402, 440, 667] {
                let orientation: KeyboardOrientation = width > 440 ? .landscape : .portrait
                let layout = KeyboardLayout(
                    width: width, orientation: orientation, language: phonetic, letters: letters
                )
                let standard = KeyboardLayout(width: width, orientation: orientation, language: .russian)
                XCTAssertEqual(layout.keys.map(\.frame), standard.keys.map(\.frame))
                for (row, expectedRow) in expected.enumerated() {
                    let keys = layout.keys.filter { $0.row == row && $0.character != nil }
                    let letters = keys.sorted { $0.frame.minX < $1.frame.minX }.compactMap(\.character)
                    XCTAssertEqual(letters.joined(), expectedRow)
                }
            }
        }
    }

    func testPhoneticRussianKeepsProtectedFieldsLiteralAndLegacySettingsReadable() {
        let settings = LanguageSettings(defaults: defaults)
        defaults.set("ru", forKey: "settings.keyboardLayout")
        XCTAssertEqual(settings.keyboardLanguages, [.russian])
        settings.keyboardLanguages = [.russianPhonetic, .english, .russian, .russianPhonetic]
        XCTAssertEqual(settings.keyboardLanguages, [.russianPhonetic, .english, .russian])
        XCTAssertEqual(defaults.string(forKey: "settings.keyboardLayout"), "ru")
        target.textContentType = .username
        engine.language = .russianPhonetic
        engine.letterLayout = .yaverty
        engine.configureForField()
        type("ключь")
        XCTAssertEqual(target.text, "ключь")
        XCTAssertEqual(engine.suggestions, [])
        XCTAssertFalse(TypingJournal.allows(field: engine.field, target: target))
    }

    func testRussianPhoneticTypesAndSwitchesIndependentlyOfStandardRussian() throws {
        let phonetic = try XCTUnwrap(KeyboardLanguage(rawValue: "ru-phonetic"))
        let yaverty = try XCTUnwrap(KeyboardLetterLayout(rawValue: "yaverty"))
        let settings = LanguageSettings(defaults: defaults)
        settings.keyboardLanguages = [.english, .russian, phonetic]
        settings.supportedDictationLanguages = ["en-US", "ru-RU"]
        settings.dictationFollowsKeyboard = true
        let view = FullKeyboardView(model: KeyboardViewModel(), target: target)
        view.languageSettings = settings
        view.frame = CGRect(x: 0, y: 0, width: 393, height: 262)
        view.layoutIfNeeded()
        XCTAssertEqual(view.engine.language, .english)
        view.switchLanguage(by: 1)
        XCTAssertEqual(view.engine.language, .russian)
        XCTAssertEqual(view.plane.spaceLabel, "Русский")
        XCTAssertEqual(settings.keyboardDictationLanguage(), "ru-RU")
        view.switchLanguage(by: 1)
        XCTAssertEqual(view.engine.language, phonetic)
        XCTAssertEqual(view.plane.spaceLabel, "Фонетика")
        XCTAssertEqual(settings.keyboardDictationLanguage(), "ru-RU")
        XCTAssertEqual(view.engine.autocorrect.language, .russian)
        XCTAssertNil(view.engine.partnerLanguage)
        XCTAssertNil(view.engine.autocorrect.decoder)
        XCTAssertEqual(phonetic.inputModeLanguage, "ru-RU")
        XCTAssertEqual(phonetic.spellCheckLanguage(available: ["en_US", "ru_RU"]), "ru_RU")
        XCTAssertNil(phonetic.spellCheckLanguage(available: ["en_US"]))
        XCTAssertEqual(KeyboardLanguage.matching("ru-RU"), .russian)

        func tapPosition(_ row: Int, _ column: Int) throws {
            let keys = view.engine.layout.keys.filter { $0.row == row && $0.character != nil }
                .sorted { $0.frame.minX < $1.frame.minX }
            let key = try XCTUnwrap(keys.dropFirst(column).first)
            tap(key.kind, on: view.plane)
        }
        tap(.shift, on: view.plane)
        for (row, column) in [(0, 9), (0, 3), (0, 7), (2, 3), (0, 2), (0, 4)] {
            try tapPosition(row, column)
        }
        XCTAssertEqual(target.text, "Привет")
        settings.setLetterLayout(yaverty, for: phonetic)
        view.syncSettings()
        try tapPosition(0, 1)
        try tapPosition(2, 3)
        XCTAssertEqual(target.text, "Приветвж")
        try typeRussianHolds(on: view)
        XCTAssertEqual(target.text, "Приветвжёъ")
        XCTAssertEqual(yaverty.rawValue, settings.letterLayouts[phonetic.rawValue])
        checkRestoredPhoneticKeyboard()
    }

    private func typeRussianHolds(on view: FullKeyboardView) throws {
        for (id, base, choice) in [(70, "е", "ё"), (71, "ь", "ъ")] {
            let key = try XCTUnwrap(view.engine.layout.key(.character(base)))
            view.engine.touchBegan(id: id, at: CGPoint(x: key.frame.midX, y: key.frame.midY))
            XCTAssertTrue(view.engine.openAccentMenuIfEligible(forTouch: id))
            let menu = try XCTUnwrap(view.engine.activeAccentMenu)
            let index = try XCTUnwrap(menu.options.firstIndex(of: choice))
            let cell = menu.cellFrames[index]
            let point = CGPoint(x: cell.midX, y: cell.midY)
            view.engine.touchMoved(id: id, to: point)
            view.engine.touchEnded(id: id, at: point)
        }
    }

    private func checkRestoredPhoneticKeyboard() {
        let restored = FullKeyboardView(model: KeyboardViewModel(), target: target)
        restored.languageSettings = LanguageSettings(defaults: defaults)
        XCTAssertEqual(restored.engine.language, .russianPhonetic)
        XCTAssertEqual(restored.engine.letterLayout, .yaverty)
        restored.switchLanguage(by: 1)
        XCTAssertEqual(restored.engine.language, .english)
        XCTAssertEqual(restored.engine.letterLayout, .qwerty)
        restored.switchLanguage(by: -1)
        restored.switchLanguage(by: -1)
        XCTAssertEqual(restored.engine.language, .russian)
        XCTAssertEqual(restored.engine.letterLayout, .own)
    }
}
