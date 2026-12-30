@testable import HEX
import UIKit
import XCTest

extension FullKeyboardEngineTests {
    private func sliderPlane(_ text: String = "one two three") -> KeyboardKeyPlaneView {
        target.documentIdentifier = UUID()
        target.insertText(text)
        engine.configureForField()
        let plane = KeyboardKeyPlaneView(engine: engine)
        plane.deleteSliderEnabled = true
        return plane
    }

    private func position(_ words: CGFloat) -> TypingLogTouchSample {
        deleteSample(engine, dx: -engine.layout.letterWidth * words)
    }

    func testDeleteSliderSettingsAndVisiblePreviewAreIndependentOfRetargeting() throws {
        let settings = FullKeyboardSettings(defaults: defaults)
        XCTAssertFalse(settings.deleteSlider)
        settings.deleteSlider = true
        target.documentIdentifier = UUID()
        target.insertText("Пишу в пятницу")
        let view = FullKeyboardView(model: KeyboardViewModel(), target: target)
        view.frame = CGRect(x: 0, y: 0, width: 393, height: 276)
        view.prepareForField()
        view.syncSettings(FullKeyboardSettings(defaults: defaults))
        view.layoutIfNeeded()
        XCTAssertTrue(view.plane.deleteSliderEnabled)
        XCTAssertFalse(view.plane.slideToDelete)
        let press = deleteSample(view.engine)
        view.plane.began(id: 1, sample: press)
        view.plane.moved(id: 1, sample: deleteSample(view.engine, dx: -1.2 * view.engine.layout.letterWidth))
        let label = try XCTUnwrap(view.deletePreview)
        XCTAssertEqual(label.text, "пятницу")
        XCTAssertEqual(label.frame, view.stripView.frame)
        XCTAssertTrue(label.frame.width > 0)
        view.plane.moved(id: 1, sample: press)
        XCTAssertEqual(label.text, String(localized: "Release to cancel"))
        settings.deleteSlider = false
        view.syncSettings(settings)
        XCTAssertNil(view.plane.deleteSlider)
        XCTAssertNil(label.superview)
        view.plane.ended(id: 1, sample: press)
        XCTAssertEqual(target.text, "Пишу в пятницу")
    }

    func testDeleteSliderOnlyCommitsTheWordsStillShownOnLift() {
        let plane = sliderPlane("one two, three. four")
        var previews: [String?] = []
        plane.onDeletePreview = { previews.append($0) }
        var ticks = 0
        engine.onSelectionStep = { ticks += 1 }
        plane.began(id: 1, sample: position(0))
        XCTAssertNil(plane.deleteSwipe)
        plane.moved(id: 1, sample: position(0.25))
        XCTAssertTrue(previews.isEmpty)
        plane.moved(id: 1, sample: position(1.2))
        plane.moved(id: 1, sample: position(1.3))
        plane.moved(id: 1, sample: position(2.2))
        plane.moved(id: 1, sample: position(1.5))
        plane.repeatDelete(heldFor: 8)
        XCTAssertEqual(previews, ["four", "three. four", "four"])
        XCTAssertEqual(ticks, 3)
        XCTAssertEqual(target.text, "one two, three. four")
        plane.ended(id: 1, sample: position(3))
        XCTAssertEqual(target.text, "one two, three. ")
        XCTAssertNil(plane.deleteSlider)
        XCTAssertEqual(previews, ["four", "three. four", "four", nil])
        XCTAssertTrue(engine.touches.isEmpty)
    }

    func testDeleteSliderCancellationAndReturningToDeleteNeverEditTheField() {
        let plane = sliderPlane()
        var edits = 0
        target.onTextDidChange = { edits += 1 }
        for touch in 1 ... 4 {
            plane.began(id: touch, sample: position(0))
            plane.moved(id: touch, sample: position(2.1))
            XCTAssertEqual(plane.deleteSlider?.words, 2)
            switch touch {
            case 1:
                plane.moved(id: touch, sample: position(0.1))
                XCTAssertEqual(plane.deleteSlider?.preview, "")
                plane.ended(id: touch, sample: position(0.1))
            case 2: plane.ended(id: touch, sample: position(0))
            case 3: plane.cancelled(id: touch, sample: position(2.1))
            default: plane.cancelAllTouches()
            }
            XCTAssertNil(plane.deleteSlider)
        }
        XCTAssertEqual(target.text, "one two three")
        XCTAssertEqual(edits, 0)
    }

    func testDeleteSliderTapRepeatAndRolloverKeepTheirOrder() throws {
        let plane = sliderPlane()
        plane.began(id: 1, sample: position(0))
        XCTAssertEqual(target.text, "one two three")
        plane.ended(id: 1, sample: position(0))
        XCTAssertEqual(target.text, "one two thre")
        plane.began(id: 2, sample: position(0))
        plane.repeatDelete(heldFor: FullKeyboardEngine.repeatDelay / 2)
        XCTAssertEqual(target.text, "one two thre")
        plane.repeatDelete(heldFor: FullKeyboardEngine.repeatDelay)
        XCTAssertNil(plane.deleteSlider)
        XCTAssertEqual(target.text, "one two thr")
        plane.repeatDelete(heldFor: FullKeyboardEngine.repeatDelay + 0.1)
        plane.ended(id: 2, sample: position(0))
        XCTAssertEqual(target.text, "one two th")
        let key = try XCTUnwrap(engine.layout.key(.character("b")))
        let letter = TypingLogTouchSample(point: CGPoint(x: key.frame.midX, y: key.frame.midY), timestamp: 1)
        plane.began(id: 3, sample: position(0))
        plane.began(id: 4, sample: letter)
        plane.ended(id: 4, sample: letter)
        plane.ended(id: 3, sample: position(0))
        XCTAssertEqual(target.text, "one two tb")
    }

    func testDeleteSliderIgnoresASecondTouchDuringThePreview() {
        let plane = sliderPlane()
        plane.began(id: 1, sample: position(0))
        plane.moved(id: 1, sample: position(1.1))
        plane.began(id: 2, sample: position(0))
        plane.moved(id: 2, sample: position(3))
        plane.ended(id: 2, sample: position(3))
        XCTAssertEqual(plane.deleteSlider?.touchID, 1)
        XCTAssertEqual(plane.deleteSlider?.preview, "three")
        XCTAssertEqual(target.text, "one two three")
        plane.ended(id: 1, sample: position(1.1))
        XCTAssertEqual(target.text, "one two ")
    }

    func testDeleteSliderSplitRulerAndRussianGraphemeBoundaries() throws {
        engine.width = 874
        engine.orientation = .landscape
        engine.splitInLandscape = true
        let plane = sliderPlane("Мой сын 👨‍👩‍👧‍👦! ")
        for language in [KeyboardLanguage.russian, .russianPhonetic, .russianTranslit] {
            engine.language = language
            for variant in language.letterLayouts {
                engine.letterLayout = variant
                let split = try XCTUnwrap(engine.layout.split)
                plane.began(id: 1, sample: position(0))
                plane.moved(id: 1, sample: position(100))
                let slider = try XCTUnwrap(plane.deleteSlider)
                XCTAssertGreaterThan(slider.track.minX, split.middle)
                XCTAssertGreaterThanOrEqual(slider.thumb.minX, slider.track.minX - 0.01)
                plane.moved(id: 1, sample: position(2.2))
                XCTAssertEqual(slider.preview, "сын 👨‍👩‍👧‍👦! ")
                plane.cancelled(id: 1, sample: position(2.2))
            }
        }
        plane.began(id: 2, sample: position(0))
        plane.moved(id: 2, sample: position(2.2))
        plane.ended(id: 2, sample: position(2.2))
        XCTAssertEqual(target.text, "Мой ")
    }

    func testDeleteSliderPreservesTranslitOnReverseAndUsesNormalUndoOnTap() {
        target.autocorrectionType = .no
        engine.language = .russianTranslit
        let plane = sliderPlane("")
        type("sh")
        XCTAssertEqual(target.text, "ш")
        plane.began(id: 1, sample: position(0))
        plane.moved(id: 1, sample: position(1.2))
        XCTAssertEqual(plane.deleteSlider?.preview, "ш")
        plane.ended(id: 1, sample: position(0))
        type("ch")
        XCTAssertEqual(target.text, "щ")
        plane.began(id: 2, sample: position(0))
        plane.ended(id: 2, sample: position(0))
        XCTAssertEqual(target.text, "шц")
        plane.began(id: 3, sample: position(0))
        plane.moved(id: 3, sample: position(1.2))
        plane.ended(id: 3, sample: position(1.2))
        XCTAssertEqual(target.text, "")
        XCTAssertTrue(engine.composition.text.isEmpty)
    }
}
