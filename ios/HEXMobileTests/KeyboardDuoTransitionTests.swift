@testable import HEX
import UIKit
import XCTest

@MainActor
final class KeyboardDuoTransitionTests: XCTestCase {
    private func keyboard(_ target: FixtureTextTarget, joined: Bool = false) -> FullKeyboardView {
        let view = FullKeyboardView(model: KeyboardViewModel(), target: target)
        view.languageOverride = .english
        view.engine.autocorrect.isEnabled = false
        view.engine.autoCapitalizes = false
        view.engine.joinsUnfoldedKeyboard = joined
        view.engine.showsNumberRow = false
        view.plane.deleteSliderEnabled = false
        return view
    }

    private func resize(_ view: FullKeyboardView, width: CGFloat, posture: KeyboardPosture, inset: CGFloat) {
        view.engine.posture = posture
        view.engine.windowInset = inset
        view.frame = CGRect(x: 0, y: 0, width: width, height: KeyboardLayout.height(for: .portrait, posture: posture))
        view.setNeedsLayout()
        view.layoutIfNeeded()
    }

    private func press(_ key: KeyKind, in view: FullKeyboardView, id: Int = 1) throws -> TypingLogTouchSample {
        let frame = try XCTUnwrap(view.engine.layout.key(key)).frame
        let point = CGPoint(x: frame.midX, y: frame.midY)
        let sample = TypingLogTouchSample(point: point, timestamp: Double(id))
        view.plane.began(id: id, sample: sample)
        return sample
    }

    func testWideKeyboardUsesTheSameBackspaceTargetWhileScreenBoundsCatchUp() throws {
        let screens = [
            CGSize(width: 466, height: 678), CGSize(width: 678, height: 466),
            CGSize(width: 669, height: 951), CGSize(width: 951, height: 669)
        ]
        for width: CGFloat in [801, 865, 951] {
            let expected = KeyboardLayout(width: width, posture: .unfoldedWide, windowInset: (951 - width) / 2)
            let backspace = try XCTUnwrap(expected.key(.delete))
            for size in screens {
                let posture = KeyboardPosture.current(screenSize: size, isFoldable: true, keyboardWidth: width)
                XCTAssertEqual(posture, .unfoldedWide)
                let inset = posture.windowInset(screenSize: size, keyboardWidth: width)
                let layout = KeyboardLayout(width: width, posture: posture, windowInset: inset)
                XCTAssertEqual(layout.key(.delete), backspace)
                XCTAssertTrue(layout.isSplit)
                let phone = KeyboardPosture.current(screenSize: size, isFoldable: false, keyboardWidth: width)
                XCTAssertEqual(phone, .phone)
            }
        }
    }

    func testNarrowAndRotatedKeyboardsStayJoinedUntilBothHalvesFit() {
        let wide = CGSize(width: 951, height: 669)
        for width: CGFloat in [452, 528, 655, 669, SplitGeometry.minimumDuoWidth - 1] {
            let posture = KeyboardPosture.current(screenSize: wide, isFoldable: true, keyboardWidth: width)
            XCTAssertFalse(posture.splitsKeyboard)
            let inset = posture.windowInset(screenSize: wide, keyboardWidth: width)
            XCTAssertEqual(inset, max(0, (669 - width) / 2))
            XCTAssertFalse(KeyboardLayout(width: width, posture: posture, windowInset: inset).isSplit)
        }
        let cover = CGSize(width: 678, height: 466)
        let folded = KeyboardPosture.current(screenSize: cover, isFoldable: true, keyboardWidth: 528)
        XCTAssertEqual(folded, .cover)
        XCTAssertEqual(folded.windowInset(screenSize: cover, keyboardWidth: 528), 75)
        XCTAssertEqual(KeyboardPosture.phone.windowInset(screenSize: wide, keyboardWidth: 801), 0)
        XCTAssertEqual(KeyboardPosture.current(screenSize: wide, isFoldable: true), .unfoldedWide)
    }

    func testOpenDuoDoesNotInheritCompactCoverRowsOrLoseItsSplit() throws {
        let target = FixtureTextTarget(text: "abcdef")
        let view = keyboard(target)
        view.orientationOverride = FullKeyboardView.orientation(for: UITraitCollection(verticalSizeClass: .compact))
        resize(view, width: 528, posture: .cover, inset: 75)
        XCTAssertEqual(view.engine.orientation, .landscape)
        XCTAssertFalse(view.engine.layout.isSplit)

        resize(view, width: 801, posture: .unfoldedWide, inset: 75)
        let split = KeyboardLayout(width: 801, posture: .unfoldedWide, windowInset: 75)
        XCTAssertTrue(view.engine.layout.isSplit)
        XCTAssertEqual(view.preferredHeight, split.totalHeight, accuracy: 0.001)
        let backspace = try XCTUnwrap(split.key(.delete)).frame
        XCTAssertEqual(view.engine.layout.key(.delete)?.frame, backspace)
        for id in 1 ... 3 {
            let point = CGPoint(x: backspace.midX, y: backspace.midY)
            let touch = TypingLogTouchSample(point: point, timestamp: Double(id))
            view.plane.began(id: id, sample: touch)
            view.plane.ended(id: id, sample: touch)
        }
        XCTAssertEqual(target.text, "abc")
    }

    func testHeldLetterCannotRollOverIntoBackspaceAfterUnfolding() throws {
        let target = FixtureTextTarget(text: "abcdef")
        let view = keyboard(target)
        resize(view, width: 452, posture: .cover, inset: 7)
        let letter = try press(.character("m"), in: view)
        XCTAssertEqual(view.engine.touches[1]?.key.kind, .character("m"))
        resize(view, width: 801, posture: .unfoldedWide, inset: 75)
        XCTAssertTrue(view.engine.touches.isEmpty)
        let delete = try press(.delete, in: view, id: 2)
        view.plane.ended(id: 2, sample: delete)
        view.plane.ended(id: 1, sample: letter)
        XCTAssertEqual(target.text, "abcde")
    }

    func testBackspaceRepeatStopsWhenTheDuoPlatterChangesWidth() throws {
        let target = FixtureTextTarget(text: "abcdef")
        let view = keyboard(target)
        resize(view, width: 801, posture: .unfoldedWide, inset: 75)
        let delete = try press(.delete, in: view)
        XCTAssertEqual(target.text, "abcde")
        resize(view, width: 951, posture: .unfoldedWide, inset: 0)
        view.plane.repeatDelete(heldFor: FullKeyboardEngine.repeatDelay)
        view.plane.ended(id: 1, sample: delete)
        XCTAssertEqual(target.text, "abcde")
    }

    func testDetachingTheKeyboardDropsTheHeldKeyEvenWithoutAResize() throws {
        let scene = try XCTUnwrap(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let window = UIWindow(windowScene: scene)
        let target = FixtureTextTarget(text: "abc")
        let view = keyboard(target)
        view.frame = CGRect(x: 0, y: 0, width: 801, height: 255)
        view.layoutIfNeeded()
        window.addSubview(view)
        view.layoutIfNeeded()
        XCTAssertEqual(view.engine.layout.isSplit, FullKeyboardView.isFoldable)
        let letter = try press(.character("m"), in: view)
        XCTAssertFalse(view.engine.touches.isEmpty)
        view.removeFromSuperview()
        XCTAssertTrue(view.engine.touches.isEmpty)
        view.plane.ended(id: 1, sample: letter)
        XCTAssertEqual(target.text, "abc")
    }

    func testFoldingDuringADeletePreviewKeepsTheOriginalWords() throws {
        let target = FixtureTextTarget(text: "one two three")
        target.documentIdentifier = UUID()
        let view = keyboard(target)
        view.engine.configureForField()
        view.plane.deleteSliderEnabled = true
        resize(view, width: 801, posture: .unfoldedWide, inset: 75)
        var sample = try press(.delete, in: view)
        let slider = try XCTUnwrap(view.plane.deleteSlider)
        sample.point.x -= slider.step * 1.25
        view.plane.moved(id: 1, sample: sample)
        XCTAssertTrue(slider.isActive)
        XCTAssertEqual(slider.preview, "three")
        resize(view, width: 452, posture: .cover, inset: 7)
        XCTAssertNil(view.plane.deleteSlider)
        view.plane.ended(id: 1, sample: sample)
        XCTAssertEqual(target.text, "one two three")
    }
}

extension KeyboardDuoTransitionTests {
    func testPressOnOldBackspaceCannotInsertMAcrossAResize() throws {
        let target = FixtureTextTarget(text: "abcdef")
        let view = keyboard(target)
        resize(view, width: 801, posture: .unfoldedWide, inset: 75)
        let backspace = try XCTUnwrap(view.engine.layout.key(.delete)).frame
        let point = CGPoint(x: backspace.midX, y: backspace.midY)
        resize(view, width: 951, posture: .unfoldedWide, inset: 0)
        XCTAssertEqual(view.engine.layout.hitTest(point)?.kind, .character("m"))
        let touch = TypingLogTouchSample(point: point, timestamp: 1)
        view.plane.began(id: 1, sample: touch)
        resize(view, width: 801, posture: .unfoldedWide, inset: 75)
        view.plane.ended(id: 1, sample: touch)
        XCTAssertEqual(target.text, "abcdef")
    }

    func testSeparateBackspaceTapsBeforeTheNextLayoutPassNeverTypeM() throws {
        let scene = try XCTUnwrap(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let window = UIWindow(windowScene: scene)
        for joined in [true, false] {
            let target = FixtureTextTarget(text: "abcdef")
            let view = keyboard(target, joined: joined)
            if FullKeyboardView.isFoldable { window.addSubview(view) }
            resize(view, width: 951, posture: .unfoldedWide, inset: 0)
            let inset = KeyboardLayout(
                width: 801, posture: .unfoldedWide, windowInset: 75, joinsUnfoldedKeyboard: joined
            )
            let backspace = try XCTUnwrap(inset.key(.delete)).frame
            let point = CGPoint(x: backspace.midX, y: backspace.midY)
            XCTAssertEqual(view.engine.layout.hitTest(point)?.kind, .character("m"))

            view.bounds.size.width = inset.width
            for id in 1 ... 3 {
                let plane = try XCTUnwrap(view.hitTest(point, with: nil) as? KeyboardKeyPlaneView)
                let touch = TypingLogTouchSample(point: plane.convert(point, from: view), timestamp: Double(id))
                plane.began(id: id, sample: touch)
                plane.ended(id: id, sample: touch)
            }
            XCTAssertEqual(target.text, "abc", "Joined: \(joined)")
            XCTAssertEqual(view.engine.layout.width, inset.width)
            XCTAssertEqual(view.plane.bounds.width, inset.width)
            if joined || FullKeyboardView.isFoldable {
                XCTAssertEqual(view.engine.layout.key(.delete)?.frame, backspace)
            }
            view.removeFromSuperview()
        }
    }

    func testResizingTheHostInputViewBeforeTheFirstBackspaceTap() throws {
        let target = FixtureTextTarget(text: "abc")
        let view = keyboard(target, joined: true)
        let host = UIInputView(frame: CGRect(x: 0, y: 0, width: 951, height: 255), inputViewStyle: .keyboard)
        view.engine.posture = .unfoldedWide
        view.translatesAutoresizingMaskIntoConstraints = false
        host.addSubview(view)
        NSLayoutConstraint.activate([
            view.leadingAnchor.constraint(equalTo: host.leadingAnchor),
            view.trailingAnchor.constraint(equalTo: host.trailingAnchor),
            view.topAnchor.constraint(equalTo: host.topAnchor),
            view.bottomAnchor.constraint(equalTo: host.bottomAnchor)
        ])
        host.layoutIfNeeded()
        let inset = KeyboardLayout(width: 801, posture: .unfoldedWide, windowInset: 75, joinsUnfoldedKeyboard: true)
        let backspace = try XCTUnwrap(inset.key(.delete)).frame
        let point = CGPoint(x: backspace.midX, y: backspace.midY)
        XCTAssertEqual(view.engine.layout.hitTest(point)?.kind, .character("m"))
        host.frame.size.width = inset.width
        let plane = try XCTUnwrap(host.hitTest(point, with: nil) as? KeyboardKeyPlaneView)
        let touch = TypingLogTouchSample(point: plane.convert(point, from: host), timestamp: 1)
        plane.began(id: 1, sample: touch)
        plane.ended(id: 1, sample: touch)
        XCTAssertEqual(target.text, "ab")
        XCTAssertEqual(view.engine.layout.key(.delete)?.frame, backspace)
    }

    func testBackspaceAndMAreDistinctAfterMultipleResizes() throws {
        for joined in [true, false] {
            let target = FixtureTextTarget(text: "abcdef")
            let view = keyboard(target, joined: joined)
            for width: CGFloat in [801, 951, 865, 801] {
                resize(view, width: 655, posture: .unfoldedTall, inset: 7)
                XCTAssertFalse(view.engine.layout.isSplit)
                resize(view, width: width, posture: .unfoldedWide, inset: (951 - width) / 2)
                XCTAssertEqual(view.engine.layout.isSplit, !joined)
                let letter = try press(.character("m"), in: view)
                view.plane.ended(id: 1, sample: letter)
                XCTAssertEqual(target.text, "abcdefm")
                let frame = try XCTUnwrap(view.engine.layout.key(.delete)).frame
                for sampleX in [frame.minX + 1, frame.midX, frame.maxX - 1] {
                    let point = CGPoint(x: sampleX, y: frame.midY)
                    XCTAssertEqual(view.engine.key(at: point)?.kind, .delete)
                }
                let delete = try press(.delete, in: view, id: 2)
                view.plane.ended(id: 2, sample: delete)
                XCTAssertEqual(target.text, "abcdef")
            }
        }
    }

    func testRelayoutWithoutMovingTheKeysKeepsTheHeldLetter() throws {
        let target = FixtureTextTarget(text: "abc")
        let view = keyboard(target, joined: true)
        resize(view, width: 801, posture: .unfoldedWide, inset: 75)
        XCTAssertFalse(view.engine.layout.isSplit)
        let letter = try press(.character("m"), in: view)
        view.setNeedsLayout()
        view.layoutIfNeeded()
        view.plane.ended(id: 1, sample: letter)
        XCTAssertEqual(target.text, "abcm")
    }

    func testRussianKeysAndBackspaceRemainDistinctAtTheSplitThreshold() throws {
        let size = CGSize(width: 951, height: 669)
        let width = SplitGeometry.minimumDuoWidth
        let posture = KeyboardPosture.current(screenSize: size, isFoldable: true, keyboardWidth: width)
        let inset = posture.windowInset(screenSize: size, keyboardWidth: width)
        let layout = KeyboardLayout(width: width, language: .russian, posture: posture, windowInset: inset)
        XCTAssertTrue(layout.isSplit)
        for key in layout.keys where key.row == 2 {
            let point = CGPoint(x: key.frame.midX, y: key.frame.midY)
            XCTAssertEqual(layout.hitTest(point), key)
        }
        let delete = try XCTUnwrap(layout.key(.delete))
        let adjacent = try XCTUnwrap(layout.key(.character("ю")))
        XCTAssertGreaterThan(delete.frame.minX, adjacent.frame.maxX)
    }
}
