import UIKit
import XCTest
@testable import HEX

extension FullKeyboardEngineTests {
    private func russianSwipeView(
        _ field: FixtureTextTarget, language: KeyboardLanguage = .russian, split: Bool = false
    ) -> FullKeyboardView {
        let view = FullKeyboardView(model: KeyboardViewModel(), target: field)
        view.orientationOverride = split ? .landscape : .portrait
        view.frame = CGRect(x: 0, y: 0, width: split ? 874 : 393, height: split ? 238 : 262)
        view.languageOverride = language
        view.appearanceOverride = true
        view.drawsBackdrop = true
        view.swipeOverride = true
        view.engine.splitInLandscape = split
        view.layoutIfNeeded()
        return view
    }

    func testRussianSwipeSpacesShiftPunctuationAndDelete() throws {
        let (field, plane) = try swipeKeyboard(language: .russian)
        tap(.shift, on: plane)
        swipe("привет", on: plane)
        XCTAssertEqual(field.text, "Привет")
        tap(.layerSwitch(.numbers), on: plane)
        tap(.character(","), on: plane)
        tap(.layerSwitch(.letters), on: plane)
        swipe("как", on: plane)
        swipe("дела", on: plane)
        XCTAssertEqual(field.text, "Привет, как дела")
        tap(.delete, on: plane)
        XCTAssertEqual(field.text, "Привет, как")
        swipe("жизнь", on: plane)
        XCTAssertEqual(field.text, "Привет, как жизнь")
    }

    func testRussianSwipeAlternativesAndRetry() throws {
        let (field, plane) = try swipeKeyboard(language: .russian)
        swipe("кот", on: plane)
        let first = field.text
        let alternate = try XCTUnwrap(plane.engine.swipedWord?.alternatives.first)
        XCTAssertNotEqual(first, alternate)
        XCTAssertTrue(alternate.allSatisfy { "абвгдеёжзийклмнопрстуфхцчшщъыьэюя".contains($0) })
        tap(.delete, on: plane)
        XCTAssertEqual(field.text, "")
        swipe("кот", on: plane)
        XCTAssertEqual(field.text, alternate)
        let choice = try XCTUnwrap(plane.engine.suggestions.first)
        plane.engine.acceptSuggestion(choice)
        XCTAssertEqual(field.text.trimmingCharacters(in: .whitespaces), choice.replacement)
    }

    func testRussianSwipeCapsLockAndPerLetterDeletion() throws {
        let (field, plane) = try swipeKeyboard(language: .russianTranslit)
        tap(.shift, on: plane)
        tap(.shift, on: plane)
        swipe("zhuk", on: plane)
        XCTAssertEqual(field.text, "ЖУК")
        plane.engine.deletesSwipedWordsLetterByLetter = true
        tap(.delete, on: plane)
        XCTAssertEqual(field.text, "ЖУ")
    }

    func testRussianSwipeReplacesSelectionAndPreservesTheFollowingText() throws {
        // As in a text document proxy, neither context includes the selected text.
        let field = FixtureTextTarget(text: "перед  после")
        field.adjustTextPosition(byCharacterOffset: -6)
        field.selectedText = "слово"
        field.onTextDidChange = { [weak field] in field?.selectedText = nil }
        let (_, plane) = try swipeKeyboard(language: .russian, target: field)
        swipe("привет", on: plane)
        XCTAssertEqual(field.text, "перед привет после")
        XCTAssertNil(field.selectedText)
    }

    /// Use the printed letters, independent of the decoder's joined centre table.
    func testBothRussianPhoneticLayoutsSwipeAcrossTheLandscapeSplit() throws {
        for letters in [KeyboardLetterLayout.own, .yaverty] {
            let (field, plane) = try swipeKeyboard(language: .russianPhonetic)
            let keys = plane.engine
            keys.letterLayout = letters
            keys.width = 874
            keys.orientation = .landscape
            keys.splitInLandscape = true
            let split = try XCTUnwrap(keys.layout.split)
            let letterVe = try XCTUnwrap(keys.layout.key(.character("в")))
            XCTAssertEqual(letterVe.row, letters == .own ? 2 : 0)
            let points = try printedPath("привет", on: keys)
            XCTAssertTrue(points.contains { $0.x < split.leftEdge })
            XCTAssertTrue(points.contains { $0.x > split.rightEdge })
            swipe(points: points, on: plane)
            XCTAssertEqual(field.text, "привет", letters.rawValue)
        }
    }

    func testRussianSignsAndDistinctShortIOnStandardAndPhoneticLayouts() throws {
        for language in [KeyboardLanguage.russian, .russianPhonetic] {
            let (_, plane) = try swipeKeyboard(language: language)
            let decoder = try XCTUnwrap(plane.swipe?.decoder)
            let keys = plane.engine.swipeKeys
            XCTAssertNotEqual(keys.centres["й"], keys.centres["и"])
            for (input, expected) in [("подьезд", "подъезд"), ("елка", "ёлка"), ("русский", "русский")] {
                let path = SwipePath.through(input, keys: keys)
                let choices = decoder.decode(path, keys: keys, limit: 3).map(\.text)
                XCTAssertTrue(choices.contains(expected), "\(language) \(input) gave \(choices)")
            }
        }
    }

    func testStandardRussianSwipeCrossesBothHalvesInLandscape() throws {
        let view = russianSwipeView(target, split: true)
        XCTAssertTrue(view.engine.layout.isSplit)
        swipe(points: try printedPath("привет", on: view.engine), on: view.plane)
        XCTAssertEqual(target.text, "привет")
    }

    private func printedPath(_ spelling: String, on keys: FullKeyboardEngine) throws -> [CGPoint] {
        var path: [CGPoint] = []
        for letter in spelling {
            let key = try XCTUnwrap(keys.layout.keys.first { keys.keycapLabel(for: $0) == String(letter) })
            let point = CGPoint(x: key.frame.midX, y: key.frame.midY)
            let from = path.last ?? point
            let count = max(1, Int(ceil(hypot(point.x - from.x, point.y - from.y) / 6)))
            for step in 1...count {
                let ratio = CGFloat(step) / CGFloat(count)
                path.append(CGPoint(x: from.x + (point.x - from.x) * ratio, y: from.y + (point.y - from.y) * ratio))
            }
        }
        return path
    }

    func testRussianSwipeSharesOnlyTheWordListWhenChangingLayouts() throws {
        let view = russianSwipeView(target)
        let model = try XCTUnwrap(view.plane.swipe?.model)
        XCTAssertEqual(model.language, "ru")
        XCTAssertNil(view.engine.letterOdds)
        XCTAssertNil(view.engine.autocorrect.decoder)
        swipe("привет", on: view.plane, lift: false)
        XCTAssertTrue(view.engine.isSwiping)
        view.languageOverride = .russianPhonetic
        XCTAssertFalse(view.engine.isSwiping)
        XCTAssertFalse(view.plane.swipe?.owns(50) == true)
        XCTAssertTrue(view.plane.swipe?.model === model)
        XCTAssertEqual(target.text, "")
        swipe("спасибо", on: view.plane)
        XCTAssertEqual(target.text, "спасибо")
        view.swipeOverride = false
        XCTAssertNil(view.plane.swipe)
        view.languageOverride = .english
        view.swipeOverride = true
        XCTAssertEqual(view.plane.swipe?.model.language, "en")
    }

    func testRussianSwipeSwitchToEnglishDropsOldAlternativesButKeepsTheSpace() throws {
        let view = russianSwipeView(target)
        swipe("кот", on: view.plane)
        let word = target.text
        XCTAssertTrue(view.engine.suggestions.contains { $0.kind == .swiped })
        view.languageOverride = .english
        XCTAssertFalse(view.engine.suggestions.contains { $0.kind == .swiped })
        tap(.character("a"), on: view.plane)
        XCTAssertEqual(target.text, word + " a")
    }

    func testVoiceOverAndDisablingSwipesCancelTheActiveRussianStroke() throws {
        let view = russianSwipeView(target)
        swipe("спасибо", on: view.plane, lift: false)
        let trail = try XCTUnwrap(view.plane.swipe?.trail)
        XCTAssertTrue(trail.isShowing)
        view.syncSwipeTyping(voiceOver: true)
        XCTAssertNil(view.plane.swipe)
        XCTAssertFalse(trail.isShowing)
        XCTAssertFalse(view.engine.isSwiping)
        view.syncSwipeTyping(voiceOver: false)
        XCTAssertEqual(view.plane.swipe?.model.language, "ru")
        swipe("привет", on: view.plane, lift: false)
        XCTAssertTrue(view.engine.isSwiping)
        view.swipeOverride = false
        XCTAssertFalse(view.engine.isSwiping)
        XCTAssertEqual(target.text, "")
    }

    func testRussianSwipeDoesNotCarryToADifferentHostField() throws {
        let (field, plane) = try swipeKeyboard(language: .russian)
        field.documentIdentifier = UUID()
        plane.engine.configureForField()
        swipe("привет", on: plane, lift: false)
        field.documentIdentifier = UUID()
        plane.ended(id: 50, sample: sample(.zero))
        XCTAssertEqual(field.text, "")
        XCTAssertFalse(plane.engine.isSwiping)
    }

    func testTranslitSwipesFollowLatinSpellingAndReturnCyrillic() throws {
        let (field, plane) = try swipeKeyboard(language: .russianTranslit)
        var expected = ""
        for (input, output) in [
            ("privet", "привет"), ("shkola", "школа"), ("zhuk", "жук"), ("ya", "я"),
            ("chay", "чай"), ("shchuka", "щука"), ("khorosho", "хорошо"),
            ("zhizn", "жизнь"), ("podezd", "подъезд"), ("russkiy", "русский"), ("yazyk", "язык")
        ] {
            swipe(input, on: plane)
            if !expected.isEmpty { expected += " " }
            expected += output
            XCTAssertEqual(field.text, expected, input)
        }
    }

    func testTranslitSwipeEndsTheTapCombinationAndLeavesTheNextTapIndependent() throws {
        let (field, plane) = try swipeKeyboard(language: .russianTranslit)
        tap(.character("s"), on: plane)
        XCTAssertEqual(plane.engine.composition.text, "с")
        swipe("shkola", on: plane)
        XCTAssertTrue(plane.engine.composition.text.isEmpty)
        XCTAssertEqual(field.text, "с школа")
        tap(.character("s"), on: plane)
        tap(.character("h"), on: plane)
        XCTAssertEqual(field.text, "с школа ш")
    }

    func testTranslitSwipeAcceptsAlternativeKeysWithoutDuplicatingCandidates() throws {
        let (_, plane) = try swipeKeyboard(language: .russianTranslit)
        let decoder = try XCTUnwrap(plane.swipe?.decoder)
        let keys = plane.engine.swipeKeys
        for (spelling, expected) in [
            ("horosho", "хорошо"), ("xorosho", "хорошо"), ("khoroshiy", "хороший"),
            ("horoshij", "хороший"), ("russkij", "русский"), ("priwet", "привет"),
            ("tsvet", "цвет"), ("cvet", "цвет"), ("qzyk", "язык"), ("yozh", "ёж"),
            ("yest", "есть"), ("podyezd", "подъезд")
        ] {
            let path = SwipePath.through(spelling, keys: keys)
            let choices = decoder.decode(path, keys: keys, limit: 8).map(\.text)
            XCTAssertTrue(choices.prefix(3).contains(expected), "\(spelling) gave \(choices)")
            XCTAssertEqual(Set(choices).count, choices.count)
        }
    }

    func testCancellingATranslitSwipeKeepsTheUnfinishedTapSequence() throws {
        let (field, plane) = try swipeKeyboard(language: .russianTranslit)
        tap(.character("s"), on: plane)
        swipe("privet", on: plane, lift: false)
        XCTAssertTrue(plane.engine.isSwiping)
        plane.swipe?.cancelled(id: 50)
        tap(.character("h"), on: plane)
        XCTAssertEqual(field.text, "ш")
    }

    func testSwipingDismissesThePopupButATapKeepsItBriefly() {
        let field = FixtureTextTarget()
        let view = russianSwipeView(field, language: .russianTranslit)
        view.engine.showsKeyPopups = true
        swipe("shkola", on: view.plane, lift: false)
        XCTAssertTrue(view.engine.isSwiping)
        XCTAssertNil(view.plane.lingeringKind)
        view.plane.swipe?.cancelled(id: 50)
        tap(.character("s"), on: view.plane)
        XCTAssertEqual(view.plane.lingeringKind, .character("s"))
    }

    func testRussianSwipePreviewsCyrillicBeforeLiftAndOnlyCommitsOnce() async throws {
        KeyboardHints.isEnabled = true
        try await verifyRussianPreview(.russianTranslit, path: "shkola", expected: "школа")
        try await verifyRussianPreview(.russianPhonetic, path: "привет", expected: "привет", split: true)
    }

    private func verifyRussianPreview(
        _ language: KeyboardLanguage, path: String, expected: String, split: Bool = false
    ) async throws {
        let field = FixtureTextTarget()
        field.autocapitalizationType = UITextAutocapitalizationType.none
        let view = russianSwipeView(field, language: language, split: split)
        view.letterLayoutOverride = .own
        view.layoutIfNeeded()
        let plane = view.plane
        XCTAssertEqual(plane.engine.layout.isSplit, split)
        let reader = try XCTUnwrap(plane.swipe)
        // Keep the preview clock still until all points have arrived. This
        // exercises the real decoder queue without a delay between samples.
        reader.clock = { 0 }
        let points = try printedPath(path, on: plane.engine)
        let last = try XCTUnwrap(points.last)
        swipe(points: points, on: plane, lift: false)
        let preview = expectation(description: "Russian swipe preview")
        let update = plane.engine.onChange
        plane.engine.onChange = { [weak plane] in
            update?()
            if plane?.engine.swipePreview == expected { preview.fulfill() }
        }
        reader.clock = { 1 }
        plane.moved(id: 50, sample: sample(last))
        await fulfillment(of: [preview], timeout: 5)
        plane.engine.onChange = update
        XCTAssertEqual(field.text, "")
        XCTAssertEqual(plane.engine.suggestions.first?.displayText, expected)
        XCTAssertTrue(reader.trail.isShowing)
        if let dir = ProcessInfo.processInfo.environment["HEX_RENDER_DIR"] {
            view.layoutIfNeeded()
            let png = UIGraphicsImageRenderer(size: view.bounds.size).pngData { view.layer.render(in: $0.cgContext) }
            try png.write(to: URL(fileURLWithPath: dir).appendingPathComponent("\(language.rawValue)-swipe.png"))
        }
        plane.ended(id: 50, sample: sample(last))
        XCTAssertEqual(field.text, expected)
        XCTAssertNil(plane.engine.swipePreview)
    }

    func testRussianSwipesRespectVocabularyAndBlockedWordsOnBothScripts() throws {
        for language in [KeyboardLanguage.russian, .russianPhonetic, .russianTranslit] {
            let (field, plane) = try swipeKeyboard(language: language)
            let corrector = plane.engine.autocorrect
            corrector.setVocabulary(["звукино"])
            swipe(language == .russianTranslit ? "zvukino" : "звукино", on: plane)
            XCTAssertEqual(field.text, "звукино")
            corrector.blockedSuggestions = SuggestionBlockList(["привет", "звукино"])
            for (word, spelling) in [("привет", "privet"), ("звукино", "zvukino")] {
                swipe(language == .russianTranslit ? spelling : word, on: plane)
                XCTAssertNotEqual(field.text.split(separator: " ").last.map(String.init), word)
                XCTAssertFalse(plane.engine.suggestions.contains { $0.replacement == word })
            }
        }
    }

    func testRussianSwipeUsesTheSharedSuggestionFilter() throws {
        let (field, plane) = try swipeKeyboard(language: .russianTranslit)
        let model = try XCTUnwrap(plane.swipe?.model)
        let filter = OffensiveWords.bundled("ru")
        for word in ["пидор", "дерьмо"] {
            XCTAssertNotNil(model.index(of: word))
            XCTAssertTrue(filter.blocks(word, allowSwearing: false))
        }
        for allow in [false, true] {
            plane.engine.autocorrect.allowsSwearing = allow
            XCTAssertEqual(plane.engine.autocorrect.mayOffer("дерьмо"), allow)
            XCTAssertFalse(plane.engine.autocorrect.mayOffer("пидор"))
            for path in ["pidor", "dermo"] {
                swipe(path, on: plane)
                let last = field.text.split(separator: " ").last.map(String.init) ?? ""
                XCTAssertFalse(filter.blocks(last, allowSwearing: allow))
                for candidate in plane.engine.suggestions {
                    XCTAssertFalse(filter.blocks(candidate.replacement, allowSwearing: allow))
                }
            }
        }
        let keys = plane.engine.swipeKeys
        let decoder = try XCTUnwrap(plane.swipe?.decoder)
        let results = decoder.decode(SwipePath.through("dermo", keys: keys), keys: keys, limit: 8).map(\.text)
        XCTAssertTrue(results.contains("дерьмо"), "enabling the setting restores the candidate \(results)")
    }

    func testRussianSwipeRespectsProtectedFieldsEvenDuringAGesture() {
        let protected: [UITextContentType] = [
            .password, .username, .oneTimeCode, .creditCardNumber, .emailAddress, .URL
        ]
        for language in [KeyboardLanguage.russian, .russianPhonetic, .russianTranslit] {
            verifyFieldChange(language) { $0.isSecureTextEntry = true }
            for content in protected {
                verifyFieldChange(language) { $0.textContentType = content }
            }
            for type in [UIKeyboardType.asciiCapable, .emailAddress, .URL] {
                verifyFieldChange(language) { $0.keyboardType = type }
            }
        }
    }

    private func verifyFieldChange(_ language: KeyboardLanguage, change: (FixtureTextTarget) -> Void) {
        final class Field: FixtureTextTarget {
            var reads = 0
            override var documentContextBeforeInput: String? {
                reads += 1
                return super.documentContextBeforeInput
            }

            override var documentContextAfterInput: String? {
                reads += 1
                return super.documentContextAfterInput
            }
        }
        let field = Field(text: "")
        let view = russianSwipeView(field, language: language)
        let plane = view.plane
        swipe(language == .russianTranslit ? "privet" : "привет", on: plane, lift: false)
        XCTAssertTrue(plane.engine.isSwiping)
        plane.engine.showSwipePreview(["привет"])
        XCTAssertFalse(plane.engine.suggestions.isEmpty)
        change(field)
        field.reads = 0
        XCTAssertFalse(plane.engine.allowsSwipes)
        plane.ended(id: 50, sample: sample(.zero))
        view.layoutIfNeeded()
        XCTAssertEqual(field.reads, 0)
        XCTAssertEqual(field.text, "")
        XCTAssertFalse(plane.engine.isSwiping)
        XCTAssertNil(plane.engine.swipedWord)
        XCTAssertNil(plane.engine.swipePreview)
        XCTAssertTrue(plane.engine.suggestions.isEmpty)
    }
}
