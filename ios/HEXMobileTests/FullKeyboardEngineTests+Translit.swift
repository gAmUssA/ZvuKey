import UIKit
import XCTest
@testable import HEX

extension FullKeyboardEngineTests {
    private func useTranslit() {
        target.autocorrectionType = .no
        engine.language = .russianTranslit
        engine.configureForField()
    }

    func testTranslitReplacesOnlyTheActiveKeysAndPreservesCase() {
        target.insertText("Hello! ")
        useTranslit()
        target.onTextDidChange = { [weak engine] in engine?.textDidChange() }
        tap(.shift)
        type("shkola zhuk ya privet schyot pod''ezd zhizn'")
        XCTAssertEqual(target.text, "Hello! Школа жук я привет счёт подъезд жизнь")
        XCTAssertEqual(engine.autocorrect.language, .russian)
        XCTAssertNil(engine.autocorrect.decoder)
    }

    func testTranslitBackspaceWalksOneKeyAtATime() {
        target.autocapitalizationType = .sentences
        useTranslit()
        type("shch")
        XCTAssertEqual(target.text, "Щ")
        for expected in ["Шц", "Ш", "С", ""] {
            tap(.delete)
            XCTAssertEqual(target.text, expected)
        }
        type("ya")
        XCTAssertEqual(target.text, "Я")
        tap(.delete)
        type("u")
        XCTAssertEqual(target.text, "Ю")
    }

    func testTranslitDoesNotRevisePastedTextOrCrossModes() {
        useTranslit()
        engine.insert("с", source: "paste")
        type("h s")
        tap(.layerSwitch(.numbers))
        tap(.layerSwitch(.letters))
        type("h s")
        engine.language = .english
        type("h sh ")
        engine.language = .russianTranslit
        type("zh")
        XCTAssertEqual(target.text, "сх сх сh sh ж")
    }

    func testTranslitRejectsStaleSequencesAfterMovingTheCursorOrChangingFields() {
        target.insertText("с ")
        target.documentIdentifier = UUID()
        useTranslit()
        type("s")
        target.adjustTextPosition(byCharacterOffset: -2)
        engine.textDidChange()
        type("h")
        XCTAssertEqual(target.text, "сх с")
        target.adjustTextPosition(byCharacterOffset: 2)
        engine.textDidChange()
        type("s")
        target.documentIdentifier = UUID()
        type("h")
        XCTAssertEqual(target.text, "сх ссх")
        type("s")
        target.selectedText = "с"
        engine.textDidChange()
        XCTAssertTrue(engine.composition.text.isEmpty)
    }

    func testTranslitDoesNotReviseAnIdenticalLetterElsewhereInAShortField() {
        target.hidesAfterText = true
        target.insertText(" мир с")
        target.adjustTextPosition(byCharacterOffset: -6)
        useTranslit()
        type("s")
        target.adjustTextPosition(byCharacterOffset: 6)
        engine.textDidChange()
        type("h")
        XCTAssertEqual(target.text, "с мир сх")
    }

    func testTranslitCommitsBeforeReturnSpaceAndEnglish() {
        engine.language = .russianTranslit
        engine.configureForField()
        type("privet ")
        type("ya")
        tap(.returnKey)
        type("sh")
        tap(.space)
        tap(.delete)
        tap(.delete)
        XCTAssertEqual(target.text, "привет я\n")
        engine.language = .english
        type("shzhya")
        XCTAssertEqual(target.text, "привет я\nshzhya")
    }

    func testTranslitLeavesSensitiveAndASCIITypingLiteral() {
        for content in [UITextContentType.password, .username, .oneTimeCode, .creditCardNumber, .emailAddress, .URL] {
            target.textContentType = content
            useTranslit()
            type("shzhya")
            XCTAssertTrue(target.text.hasSuffix("shzhya"), content.rawValue)
            XCTAssertTrue(engine.composition.text.isEmpty)
            XCTAssertTrue(engine.suggestions.isEmpty)
            down(7, .character("e"))
            XCTAssertFalse(engine.openAccentMenuIfEligible(forTouch: 7))
            up(7, .character("e"))
        }
        target.textContentType = nil
        for keyboard in [UIKeyboardType.asciiCapable, .emailAddress, .URL, .default] {
            target.keyboardType = keyboard
            target.isSecureTextEntry = keyboard == .default
            useTranslit()
            type("shzhya")
            XCTAssertTrue(target.text.hasSuffix("shzhya"))
            XCTAssertTrue(engine.composition.text.isEmpty)
        }
    }

    func testTranslitHoldsOfferCyrillicAlternatives() throws {
        useTranslit()
        for (base, choice) in [("e", "ё"), ("s", "щ"), ("'", "ъ")] {
            down(7, .character(base))
            XCTAssertTrue(engine.openAccentMenuIfEligible(forTouch: 7))
            let menu = try XCTUnwrap(engine.activeAccentMenu)
            let index = try XCTUnwrap(menu.options.firstIndex(of: choice))
            let cell = menu.cellFrames[index]
            let point = CGPoint(x: cell.midX, y: cell.midY)
            engine.touchMoved(id: 7, to: point)
            engine.touchEnded(id: 7, at: point)
        }
        XCTAssertEqual(target.text, "ёщъ")
    }

    func testTranslitHintsAndPopupsFollowTheActiveCombinationOnSplitKeys() throws {
        engine.width = 874
        engine.orientation = .landscape
        engine.splitInLandscape = true
        useTranslit()
        XCTAssertTrue(engine.layout.isSplit)
        for (input, output) in [("s", "с"), ("h", "ш"), ("c", "ц"), ("h", "щ"),
                               ("u", "у"), ("k", "к"), ("a", "а"), ("y", "й"), ("a", "я")] {
            let key = try XCTUnwrap(engine.layout.key(.character(input)))
            XCTAssertEqual(engine.keycapLabel(for: key), input)
            XCTAssertEqual(engine.russianOutput(for: key, translitHints: engine.translitHints), output)
            XCTAssertEqual(engine.displayLabel(for: key), output)
            tap(key.kind)
            XCTAssertTrue(target.text.hasSuffix(output))
        }
        XCTAssertEqual(target.text, "щукая")
        tap(.layerSwitch(.numbers))
        XCTAssertTrue(engine.translitHints.isEmpty)
        tap(.character("1"))
        XCTAssertEqual(target.text, "щукая1")
    }

    func testTranslitHandlesAHostOneKeystrokeBehind() {
        target = LaggingField()
        target.autocapitalizationType = UITextAutocapitalizationType.none
        let corrector = AutocorrectEngine(learnedWords: LearnedWordsStore(defaults: defaults))
        engine = FullKeyboardEngine(suggestionExecution: .immediate, target: target, autocorrect: corrector)
        engine.clock = { 100 }
        useTranslit()
        type("ya zhdu shchuku")
        XCTAssertEqual(target.text, "я жду щуку")
    }

    func testTranslitCanCapitalizeSignsAndClearsHintsForSecureFields() throws {
        useTranslit()
        tap(.shift)
        type("''")
        XCTAssertEqual(target.text, "Ъ")
        target.isSecureTextEntry = true
        engine.configureForField()
        let key = try XCTUnwrap(engine.layout.key(.character("s")))
        XCTAssertEqual(engine.displayLabel(for: key), "s")
        XCTAssertTrue(engine.translitHints.isEmpty)
    }

    func testTranslitSwitchesAndRestoresIndependentlyOfBothRussianKeyboards() {
        let settings = LanguageSettings(defaults: defaults)
        settings.keyboardLanguages = [.english, .russian, .russianPhonetic, .russianTranslit]
        settings.setLetterLayout(.yaverty, for: .russianPhonetic)
        settings.supportedDictationLanguages = ["en-US", "ru-RU"]
        settings.dictationFollowsKeyboard = true
        let view = FullKeyboardView(model: KeyboardViewModel(), target: target)
        view.languageSettings = settings
        view.frame = CGRect(x: 0, y: 0, width: 393, height: 262)
        view.layoutIfNeeded()
        view.switchLanguage(by: -1)
        XCTAssertEqual(view.engine.language, .russianTranslit)
        XCTAssertEqual(view.plane.spaceLabel, "Транслит")
        XCTAssertEqual(settings.keyboardDictationLanguage(), "ru-RU")
        for key in ["s", "h"] { tap(.character(key), on: view.plane) }
        XCTAssertEqual(target.text, "ш")
        let restored = FullKeyboardView(model: KeyboardViewModel(), target: target)
        restored.languageSettings = LanguageSettings(defaults: defaults)
        XCTAssertEqual(restored.engine.language, .russianTranslit)
        restored.switchLanguage(by: -1)
        XCTAssertEqual(restored.engine.language, .russianPhonetic)
        XCTAssertEqual(restored.engine.letterLayout, .yaverty)
    }
}
