@testable import HEX
import UIKit
import XCTest

@MainActor
private final class SliderField: FixtureTextTarget {
    var hideBefore = false
    var contextReads = 0
    var insertions = 0

    override var documentContextBeforeInput: String? {
        contextReads += 1
        return hideBefore ? nil : super.documentContextBeforeInput
    }

    override var documentContextAfterInput: String? {
        contextReads += 1
        return super.documentContextAfterInput
    }

    override func insertText(_ inserted: String) {
        insertions += 1
        super.insertText(inserted)
    }
}

extension FullKeyboardEngineTests {
    private func guardedSlider() -> (SliderField, KeyboardKeyPlaneView) {
        let field = SliderField(text: "один два три")
        field.documentIdentifier = UUID()
        let keys = FullKeyboardEngine(
            suggestionExecution: .immediate,
            target: field,
            autocorrect: AutocorrectEngine(learnedWords: LearnedWordsStore(defaults: defaults))
        )
        keys.width = 393
        keys.configureForField()
        let plane = KeyboardKeyPlaneView(engine: keys)
        plane.deleteSliderEnabled = true
        return (field, plane)
    }

    func testDeleteSliderChecksFieldTraitsBeforeReadingTheProxy() {
        let (field, plane) = guardedSlider()
        let keys = plane.engine
        func blocked() {
            field.contextReads = 0
            XCTAssertNil(DeleteSlider(engine: keys, touchID: 5, startX: 335))
            XCTAssertEqual(field.contextReads, 0)
        }
        field.isSecureTextEntry = true
        blocked()
        field.isSecureTextEntry = false
        for trait in LiveFieldTyping.privateContent.union([.username, .emailAddress, .URL]) {
            field.textContentType = trait
            blocked()
        }
        field.textContentType = nil
        for trait in [UIKeyboardType.emailAddress, .URL, .numberPad, .decimalPad] {
            field.keyboardType = trait
            blocked()
        }
        field.keyboardType = .default
        keys.incognito = true
        blocked()
        keys.incognito = false
        field.selectedText = "три"
        blocked()
        field.selectedText = nil
        field.documentIdentifier = nil
        blocked()
        let press = deleteSample(keys)
        plane.began(id: 1, sample: press)
        XCTAssertNil(plane.deleteSlider)
        XCTAssertNil(plane.deleteSwipe)
        plane.ended(id: 1, sample: press)
        XCTAssertEqual(field.text, "один два тр")
    }

    func testDeleteSliderOnlyCommitsToTheOriginalDocumentCursorAndText() {
        let changes: [(SliderField, FullKeyboardEngine) -> Void] = [
            { field, _ in field.documentIdentifier = UUID() },
            { field, _ in field.documentIdentifier = nil },
            { field, _ in field.selectedText = "два" },
            { field, _ in field.hideBefore = true },
            { field, _ in field.hidesAfterText = true },
            { field, _ in field.adjustTextPosition(byCharacterOffset: -1) },
            { field, _ in field.insertText("!") },
            { field, _ in field.textContentType = .password },
            { _, keys in keys.incognito = true },
            { _, keys in keys.width = 320 }
        ]
        for (index, change) in changes.enumerated() {
            let (field, plane) = guardedSlider()
            let keys = plane.engine
            let slide = deleteSample(keys, dx: -keys.layout.letterWidth * 2.2)
            plane.began(id: 1, sample: deleteSample(keys))
            plane.moved(id: 1, sample: slide)
            XCTAssertEqual(plane.deleteSlider?.preview, "два три")
            change(field, keys)
            let prior = (field.text, field.insertions)
            plane.ended(id: 1, sample: slide)
            XCTAssertEqual(field.text, prior.0, "Change \(index)")
            XCTAssertEqual(field.insertions, prior.1)
            XCTAssertNil(plane.deleteSlider)
        }
    }

    func testDeleteSliderCannotRestoreTextAfterAProxyDropsADeletion() {
        let (field, plane) = guardedSlider()
        let keys = plane.engine
        let press = deleteSample(keys)
        plane.began(id: 1, sample: press)
        plane.moved(id: 1, sample: deleteSample(keys, dx: -keys.layout.letterWidth * 2.2))
        field.hideBefore = true
        plane.moved(id: 1, sample: press)
        XCTAssertNil(plane.deleteSlider)
        field.hideBefore = false
        plane.ended(id: 1, sample: press)
        XCTAssertEqual(field.text, "один два три")
        XCTAssertEqual(field.insertions, 0)
    }

    func testDeleteSliderStopsIfTheHostSwitchesFieldsDuringCommit() {
        let (field, plane) = guardedSlider()
        let keys = plane.engine
        var edits = 0
        keys.onEdit = { edits += 1 }
        field.onTextDidChange = { [weak field] in
            field?.documentIdentifier = UUID()
            field?.textContentType = .password
            field?.contextReads = 0
        }
        let slide = deleteSample(keys, dx: -keys.layout.letterWidth * 2.2)
        plane.began(id: 1, sample: deleteSample(keys))
        plane.moved(id: 1, sample: slide)
        plane.ended(id: 1, sample: slide)
        XCTAssertEqual(field.text, "один два тр")
        XCTAssertEqual(field.insertions, 0)
        XCTAssertEqual(field.contextReads, 0)
        XCTAssertEqual(edits, 0)
    }

    func testDeleteSliderDropsALateLiftAfterEngineCancellation() {
        let (field, plane) = guardedSlider()
        let keys = plane.engine
        let slide = deleteSample(keys, dx: -keys.layout.letterWidth * 2.2)
        plane.began(id: 1, sample: deleteSample(keys))
        plane.moved(id: 1, sample: slide)
        keys.cancelAllTouches()
        plane.ended(id: 1, sample: slide)
        plane.began(id: 2, sample: deleteSample(keys))
        keys.cancelAllTouches()
        plane.began(id: 3, sample: deleteSample(keys))
        plane.cancelAllTouches()
        XCTAssertNil(plane.deleteSlider)
        XCTAssertEqual(field.text, "один два три")
    }

    func testDeleteSliderStopsRepeatingWhenDraggedOutOfAProtectedKey() {
        let (field, plane) = guardedSlider()
        let keys = plane.engine
        field.textContentType = .emailAddress
        let slide = deleteSample(keys, dx: -keys.layout.letterWidth * 2.2)
        plane.began(id: 1, sample: deleteSample(keys))
        plane.moved(id: 1, sample: slide)
        plane.repeatDelete(heldFor: 2)
        plane.ended(id: 1, sample: slide)
        XCTAssertNil(plane.deleteSlider)
        XCTAssertEqual(field.text, "один два тр")
    }

    func testDeleteSliderNeverSplitsAnOversizedWordOrRepeatsInANewField() {
        let (field, plane) = guardedSlider()
        let keys = plane.engine
        field.insertText(String(repeating: "й", count: 81))
        let original = field.text
        let press = deleteSample(keys)
        let slide = deleteSample(keys, dx: -2.2 * keys.layout.letterWidth)
        plane.began(id: 1, sample: press)
        plane.moved(id: 1, sample: slide)
        XCTAssertEqual(plane.deleteSlider?.words, 0)
        plane.ended(id: 1, sample: slide)
        plane.began(id: 2, sample: press)
        field.documentIdentifier = UUID()
        plane.repeatDelete(heldFor: 1)
        plane.repeatDelete(heldFor: 2)
        plane.ended(id: 2, sample: press)
        XCTAssertEqual(field.text, original)
    }

    func testDeleteSliderLimitsBothContextWindowsInBytes() {
        let (field, plane) = guardedSlider()
        let keys = plane.engine
        func slider() -> DeleteSlider? {
            DeleteSlider(engine: keys, touchID: 1, startX: 335)
        }
        field.insertText(String(repeating: "я", count: (4096 - field.text.utf8.count) / 2))
        XCTAssertEqual(field.text.utf8.count, 4096)
        XCTAssertNotNil(slider())
        field.insertText("x")
        XCTAssertNil(slider())
        field.insertText(String(repeating: "ы", count: 2048))
        field.adjustTextPosition(byCharacterOffset: -2049)
        XCTAssertNil(slider())
        field.adjustTextPosition(byCharacterOffset: 1)
        field.deleteBackward()
        XCTAssertNotNil(slider())
    }

    func testDeleteSliderLeavesTextAfterTheCursorAndNotifiesOnce() {
        let (field, plane) = guardedSlider()
        let keys = plane.engine
        field.adjustTextPosition(byCharacterOffset: -4)
        var edits = 0
        keys.onEdit = { edits += 1 }
        let slide = deleteSample(keys, dx: -keys.layout.letterWidth * 1.2)
        plane.began(id: 1, sample: deleteSample(keys))
        plane.moved(id: 1, sample: slide)
        XCTAssertEqual(plane.deleteSlider?.preview, "два")
        plane.ended(id: 1, sample: slide)
        XCTAssertEqual(field.text, "один  три")
        XCTAssertEqual(edits, 1)
        XCTAssertEqual(field.insertions, 0)
    }

    func testDeleteSliderVoiceOverOffersOneWordOnlyInEligibleFields() throws {
        let (field, plane) = guardedSlider()
        let key = try XCTUnwrap(plane.engine.layout.key(.delete))
        let action = KeyboardAccessibilityKey(key: key, plane: plane)
        XCTAssertEqual(action.accessibilityCustomActions?.count, 1)
        XCTAssertTrue(action.activate(.deleteWord))
        XCTAssertEqual(field.text, "один два ")
        field.isSecureTextEntry = true
        XCTAssertNil(action.accessibilityCustomActions)
        XCTAssertFalse(action.activate(.deleteWord))
        field.isSecureTextEntry = false
        plane.deleteSliderEnabled = false
        XCTAssertNil(action.accessibilityCustomActions)
        XCTAssertFalse(action.activate(.deleteWord))
        XCTAssertEqual(field.text, "один два ")
        plane.deleteSliderEnabled = true
        field.deleteBackward(field.text.count)
        XCTAssertNil(action.accessibilityCustomActions)
        XCTAssertFalse(action.activate(.deleteWord))
    }
}
