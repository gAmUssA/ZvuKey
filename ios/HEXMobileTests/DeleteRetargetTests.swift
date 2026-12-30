import UIKit
import XCTest
@testable import HEX

@MainActor
final class DeleteRetargetTests: XCTestCase {
    private let suite = UUID().uuidString
    private var defaults: UserDefaults!
    private var field: FixtureTextTarget!
    private var plane: KeyboardKeyPlaneView!
    private var engine: FullKeyboardEngine { plane.engine }

    override func setUp() async throws {
        defaults = UserDefaults(suiteName: suite)!
        field = FixtureTextTarget(text: "two three ")
        field.autocapitalizationType = UITextAutocapitalizationType.none
        let keys = FullKeyboardEngine(suggestionExecution: .immediate, target: field,
                                      autocorrect: AutocorrectEngine(learnedWords: LearnedWordsStore(defaults: defaults)))
        keys.width = 393
        keys.configureForField()
        plane = KeyboardKeyPlaneView(engine: keys)
    }

    override func tearDown() async throws {
        plane.cancelAllTouches()
        defaults.removePersistentDomain(forName: suite)
    }

    private func sample(_ kind: KeyKind, dx: CGFloat = 0, dy: CGFloat = 0) -> TypingLogTouchSample {
        let frame = engine.layout.key(kind)!.frame
        return TypingLogTouchSample(point: CGPoint(x: frame.midX + dx, y: frame.midY + dy), timestamp: 1)
    }

    private func enableSwipe() throws {
        plane.swipe = SwipeTyping(engine: engine, model: try XCTUnwrap(TypingDecoderModel.bundled("en")))
    }

    func testOffByDefaultAndOrdinaryTapIsUnchanged() {
        let settings = FullKeyboardSettings(defaults: defaults)
        XCTAssertFalse(settings.slideToDelete)
        XCTAssertFalse(plane.slideToDelete)
        plane.began(id: 1, sample: sample(.character("m")))
        plane.moved(id: 1, sample: sample(.delete))
        plane.ended(id: 1, sample: sample(.delete))
        XCTAssertEqual(field.text, "two three m")
        settings.slideToDelete = true
        plane.slideToDelete = FullKeyboardSettings(defaults: defaults).slideToDelete
        XCTAssertTrue(plane.slideToDelete)
        let letter = sample(.character("l"))
        plane.began(id: 2, sample: letter)
        plane.ended(id: 2, sample: letter)
        XCTAssertEqual(field.text, "two three ml")
    }

    func testDeleteSliderKeepsRetargetedPressAndRepeatImmediate() {
        field.documentIdentifier = UUID()
        plane.slideToDelete = true
        plane.deleteSliderEnabled = true
        plane.began(id: 1, sample: sample(.character("m"), dx: 5))
        plane.moved(id: 1, sample: sample(.delete))
        XCTAssertEqual(field.text, "two three")
        XCTAssertNil(plane.deleteSlider)
        XCTAssertNil(plane.deleteSwipe)
        plane.repeatDelete(heldFor: FullKeyboardEngine.repeatDelay + 0.01)
        plane.ended(id: 1, sample: sample(.delete))
        XCTAssertEqual(field.text, "two thre")
    }

    func testMoveFromMPressesOnceThenUsesStandardHoldAndCancel() throws {
        try enableSwipe()
        plane.slideToDelete = true
        let to = sample(.delete)
        plane.began(id: 1, sample: sample(.character("m"), dx: 5))
        plane.moved(id: 1, sample: to)
        XCTAssertEqual(engine.touches[1]?.key.kind, .delete)
        XCTAssertFalse(engine.isSwiping)
        XCTAssertEqual(field.text, "two three")
        plane.moved(id: 1, sample: to)
        XCTAssertEqual(field.text, "two three")
        XCTAssertEqual(plane.deleteSwipe?.touchID, 1)
        engine.repeatDelete(heldFor: FullKeyboardEngine.repeatDelay + 0.01)
        XCTAssertEqual(field.text, "two thre")
        plane.cancelled(id: 1, sample: to)
        XCTAssertNil(plane.deleteSwipe)
        XCTAssertTrue(engine.touches.isEmpty)
        XCTAssertEqual(field.text, "two thre")
    }

    func testLiftFromLWithoutMoveAndDirectDeleteEachDeleteOnce() {
        plane.slideToDelete = true
        let to = sample(.delete)
        plane.began(id: 1, sample: sample(.character("l"), dy: 5))
        plane.ended(id: 1, sample: to)
        XCTAssertEqual(field.text, "two three")
        plane.began(id: 2, sample: to)
        plane.ended(id: 2, sample: to)
        XCTAssertEqual(field.text, "two thre")
        XCTAssertTrue(engine.touches.isEmpty)
        XCTAssertNil(plane.deleteSwipe)
    }

    func testGapAndDistantLettersDoNotErase() throws {
        plane.slideToDelete = true
        let delete = try XCTUnwrap(engine.layout.key(.delete))
        let gap = TypingLogTouchSample(point: CGPoint(x: delete.frame.minX - 0.5, y: delete.frame.midY), timestamp: 1)
        XCTAssertEqual(engine.layout.hitTest(gap.point)?.kind, .delete)
        plane.began(id: 1, sample: sample(.character("m")))
        plane.moved(id: 1, sample: gap)
        plane.ended(id: 1, sample: gap)
        plane.began(id: 2, sample: sample(.character("a")))
        plane.ended(id: 2, sample: sample(.delete))
        XCTAssertEqual(field.text, "two three ma")
    }

    func testShortPromotedStrokeOnlyDeletesOnLift() throws {
        try enableSwipe()
        plane.slideToDelete = true
        plane.began(id: 1, sample: sample(.character("l"), dy: 4))
        let cap = try XCTUnwrap(engine.layout.key(.delete)?.frame)
        let edge = TypingLogTouchSample(point: CGPoint(x: cap.maxX - 2, y: cap.maxY + 0.5), timestamp: 1.1)
        XCTAssertEqual(engine.layout.hitTest(edge.point)?.kind, .delete)
        plane.moved(id: 1, sample: edge)
        XCTAssertTrue(engine.isSwiping)
        plane.moved(id: 1, sample: sample(.delete))
        XCTAssertEqual(field.text, "two three ")
        plane.ended(id: 1, sample: sample(.delete))
        XCTAssertEqual(field.text, "two three")
        XCTAssertFalse(engine.isSwiping)
        XCTAssertNil(plane.deleteSwipe)
    }

    func testGenuineSwipeEndingOnDeleteKeepsItsWord() throws {
        try enableSwipe()
        plane.slideToDelete = true
        let path = SwipePath.through("mail", keys: engine.swipeKeys)
        for (i, point) in path.enumerated() {
            let s = TypingLogTouchSample(point: point, timestamp: 1 + Double(i) * 0.02)
            if i == 0 { plane.began(id: 1, sample: s) } else { plane.moved(id: 1, sample: s) }
        }
        XCTAssertTrue(engine.isSwiping)
        plane.ended(id: 1, sample: sample(.delete))
        XCTAssertTrue(field.text.hasPrefix("two three "))
        XCTAssertFalse(engine.isSwiping)
    }

    func testAccentMenuAndLeavingTheNeighborhoodCannotDelete() {
        plane.slideToDelete = true
        let letter = sample(.character("l"), dy: 5)
        plane.began(id: 1, sample: letter)
        XCTAssertTrue(engine.openAccentMenuIfEligible(forTouch: 1))
        plane.moved(id: 1, sample: sample(.delete))
        XCTAssertNil(plane.deleteSwipe)
        plane.cancelled(id: 1, sample: sample(.delete))
        XCTAssertEqual(field.text, "two three ")

        plane.began(id: 2, sample: letter)
        plane.moved(id: 2, sample: sample(.character("a")))
        plane.moved(id: 2, sample: letter)
        plane.ended(id: 2, sample: sample(.delete))
        XCTAssertTrue(field.text.hasPrefix("two three "))
        XCTAssertNil(plane.deleteSwipe)
    }

    func testRolloverCancellationAndDisablingCannotErase() {
        plane.slideToDelete = true
        let from = sample(.character("m"))
        let to = sample(.delete)
        plane.began(id: 1, sample: from)
        plane.cancelled(id: 1, sample: to)
        XCTAssertEqual(field.text, "two three ")
        plane.began(id: 2, sample: from)
        plane.began(id: 3, sample: sample(.character("l")))
        plane.ended(id: 2, sample: to)
        plane.ended(id: 3, sample: to)
        XCTAssertEqual(field.text, "two three ml")
        plane.began(id: 4, sample: from)
        plane.slideToDelete = false
        plane.ended(id: 4, sample: to)
        XCTAssertEqual(field.text, "two three mlm")
    }
}
