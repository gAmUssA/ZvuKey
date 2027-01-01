import UIKit
import XCTest
@testable import HEX

@MainActor
final class KeyboardPlacementTests: XCTestCase {
    private let suite = "zvukey.placement.\(UUID().uuidString)"
    private var defaults: UserDefaults!
    private var savedPlacement: HexKeyPlacement!

    override func setUp() async throws {
        defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        savedPlacement = HexKeyPlacement.current
    }

    override func tearDown() async throws {
        defaults.removePersistentDomain(forName: suite)
        HexKeyPlacement.current = savedPlacement
    }

    private var correction: [KeyboardSuggestion] {
        [
            KeyboardSuggestion(displayText: "“прив”", replacement: "прив", kind: .keepLiteral),
            KeyboardSuggestion(displayText: "привет", replacement: "привет", kind: .primary(autoReplace: true)),
            KeyboardSuggestion(displayText: "привезу", replacement: "привезу", kind: .secondary)
        ]
    }

    func testOldDictationChoiceSurvivesWithNoNewPreferences() {
        defaults.set(true, forKey: "settings.keyboardHexKeyLeft")
        let settings = FullKeyboardSettings(defaults: defaults)
        XCTAssertEqual(settings.hexKeyPlacement, .stripLeading)
        XCTAssertFalse(settings.keyHintsOnLeft)
        XCTAssertTrue(settings.showEnglishCornerHints)
        XCTAssertEqual(settings.wordSuggestionPlacement, .automatic)
        defaults.set("unrecognized", forKey: "settings.keyboardWordSuggestionPlacement")
        XCTAssertEqual(settings.wordSuggestionPlacement, .automatic)
        let unavailable = FullKeyboardSettings(defaults: nil)
        XCTAssertEqual(unavailable.hexKeyPlacement, .stripTrailing)
        XCTAssertFalse(unavailable.keyHintsOnLeft)
        XCTAssertTrue(unavailable.showEnglishCornerHints)
        XCTAssertEqual(unavailable.wordSuggestionPlacement, .automatic)
    }

    func testEnglishHintVisibilitySurvivesReopeningAndDoesNotChangeSideOrFlicks() {
        let view = FullKeyboardView(model: KeyboardViewModel(), target: FixtureTextTarget())
        let settings = FullKeyboardSettings(defaults: defaults)
        settings.keyHintsOnLeft = true
        settings.keyFlicks = false
        for show in [false, true] {
            settings.showEnglishCornerHints = show
            let saved = FullKeyboardSettings(defaults: defaults)
            XCTAssertEqual(saved.showEnglishCornerHints, show)
            XCTAssertFalse(saved.keyFlicks)
            XCTAssertTrue(saved.keyHintsOnLeft)
            view.syncPlacement(saved)
            XCTAssertEqual(view.plane.showEnglishCornerHints, show)
            XCTAssertTrue(view.plane.keyHintsOnLeft)
        }
        defaults.set("invalid", forKey: "settings.keyboardShowEnglishCornerHints")
        XCTAssertTrue(settings.showEnglishCornerHints)
    }

    func testAllTwelvePlacementChoicesRoundTripAndUpdateTheOpenKeyboard() {
        let view = FullKeyboardView(model: KeyboardViewModel(), target: FixtureTextTarget())
        view.frame = CGRect(x: 0, y: 0, width: 393, height: 262)
        let settings = FullKeyboardSettings(defaults: defaults)
        for left in [true, false] {
            settings.hexKeyOnLeft = left
            for hints in [true, false] {
                settings.keyHintsOnLeft = hints
                for words in WordSuggestionPlacement.allCases {
                    settings.wordSuggestionPlacement = words
                    view.syncSettings(FullKeyboardSettings(defaults: defaults))
                    view.layoutIfNeeded()
                    XCTAssertEqual(view.hexKey.frame.midX < view.bounds.midX, left)
                    XCTAssertEqual(view.engine.layout.hexOnLeading, left)
                    XCTAssertEqual(view.plane.keyHintsOnLeft, hints)
                    XCTAssertEqual(view.stripView.placement, words)
                    XCTAssertFalse(view.hexKey.frame.intersects(view.stripView.frame))
                }
            }
        }
    }

    func testRankedWordsAndCentredSwipeReadingsMoveTheirBestCandidateToTheChosenEdge() {
        func words(_ kind: KeyboardSuggestion.Kind) -> [KeyboardSuggestion] {
            ["буду", "хочу", "иду"].map { KeyboardSuggestion(displayText: $0, replacement: $0, kind: kind) }
        }
        for (side, slot) in [(WordSuggestionPlacement.left, 0), (.right, 2)] {
            XCTAssertEqual(KeyboardStripView.slots(for: [], placement: side), [])
            for kind in [KeyboardSuggestion.Kind.nextWord, .swiped, .emoji, .revert, .primary(autoReplace: true)] {
                XCTAssertEqual(KeyboardStripView.slots(for: [words(kind)[0]], placement: side), [slot])
            }
            for count in [2, 3] {
                let next = Array(words(.nextWord).prefix(count))
                let swipes = Array(words(.swiped).prefix(count))
                let typed = Array(correction.prefix(count))
                XCTAssertEqual(KeyboardStripView.slots(for: next, placement: side)[0], slot)
                XCTAssertEqual(KeyboardStripView.slots(for: swipes, placement: side)[1], slot)
                XCTAssertEqual(KeyboardStripView.slots(for: typed, placement: side)[1], slot)
            }
        }
        XCTAssertEqual(KeyboardStripView.slots(for: correction), [0, 1, 2])
        XCTAssertEqual(KeyboardStripView.slots(for: [correction[1]]), [1])
        XCTAssertEqual(KeyboardStripView.slots(for: [words(.revert)[0]]), [0])
    }

    func testTappingTheVisibleWordUsesItsOwnActionAfterMovingAndRecoloring() throws {
        let strip = KeyboardStripView(frame: CGRect(x: 0, y: 0, width: 330, height: 44))
        var picked: KeyboardSuggestion?
        strip.onSelectSuggestion = { picked = $0 }
        strip.update(suggestions: correction, showsUndo: false, statusText: nil)
        for (side, order) in [(WordSuggestionPlacement.left, [1, 0, 2]), (.right, [2, 0, 1]), (.automatic, [0, 1, 2])] {
            strip.placement = side
            strip.palette = FullKeyboardPalette(isDark: side == .left)
            strip.layoutIfNeeded()
            for (index, item) in order.enumerated() {
                picked = nil
                let point = CGPoint(x: CGFloat(index) * 110 + 55, y: 22)
                let button = try XCTUnwrap(strip.hitTest(point, with: nil) as? UIControl)
                XCTAssertEqual(button.accessibilityLabel, correction[item].displayText)
                XCTAssertTrue(button.gestureRecognizers?.contains { $0 is UILongPressGestureRecognizer } == true)
                button.sendActions(for: .touchUpInside)
                XCTAssertEqual(picked, correction[item])
            }
        }
    }

    func testNoticesAndUndoReplaceTheWordsEvenWhenPreferencesOrAppearanceChange() {
        let strip = KeyboardStripView(frame: CGRect(x: 0, y: 0, width: 330, height: 44))
        strip.placement = .left
        strip.update(suggestions: correction, showsUndo: false, statusText: nil)
        XCTAssertEqual(strip.activePlacement, .left)
        for undo in [true, false] {
            strip.update(suggestions: correction, showsUndo: undo, statusText: nil, fullAccessHint: !undo)
            strip.placement = undo ? .right : .left
            strip.palette = FullKeyboardPalette(isDark: undo)
            strip.layoutIfNeeded()
            XCTAssertEqual(strip.activePlacement, .automatic)
            let labels = strip.subviews.filter(\.isAccessibilityElement).compactMap(\.accessibilityLabel)
            XCTAssertTrue(Set(labels).isDisjoint(with: correction.map(\.displayText)))
        }
        strip.update(suggestions: correction, showsUndo: false, statusText: nil)
        XCTAssertEqual(strip.activePlacement, .left)
    }

    func testSplitWordsStayOnTheChosenHalfWithTheDictationKeyOnEitherSide() throws {
        for key in [HexKeyPlacement.stripLeading, .stripTrailing] {
            let layouts = [
                KeyboardLayout(width: 667, orientation: .landscape, horizontalInset: 44,
                               language: .russianPhonetic, hexPlacement: key, splitInLandscape: true),
                KeyboardLayout(width: 874, orientation: .landscape, horizontalInset: 59,
                               language: .russianTranslit, hexPlacement: key, splitInLandscape: true),
                KeyboardLayout(width: 801, posture: .unfoldedWide, windowInset: 75, hexPlacement: key)
            ]
            for layout in layouts {
                let split = try XCTUnwrap(layout.split)
                let control = try XCTUnwrap(layout.key(.hex))
                XCTAssertEqual(layout.suggestionFrame(for: .automatic), layout.stripFrame)
                for side in [WordSuggestionPlacement.left, .right] {
                    let frame = layout.suggestionFrame(for: side)
                    XCTAssertEqual(frame.midX < split.middle, side == .left)
                    XCTAssertTrue(layout.stripHintBand.insetBy(dx: -0.1, dy: 0).contains(frame))
                    XCTAssertFalse(frame.intersects(control.hitFrame))
                    XCTAssertGreaterThanOrEqual(frame.width / 3, 88)
                }
            }
        }
    }
}

extension KeyboardPlacementTests {
    func testQuickFixSharesACompactStripWithAllThreeWordsAndYieldsToNotices() throws {
        for left in [false, true] {
            let strip = KeyboardStripView(frame: CGRect(x: 0, y: 0, width: 264, height: 42))
            strip.hexOnLeading = left
            strip.placement = left ? .left : .right
            var taps = 0
            strip.onQuickFix = { taps += 1 }
            strip.update(suggestions: correction, showsUndo: false, statusText: nil, quickFix: .check)
            strip.layoutIfNeeded()
            let point = CGPoint(x: left ? 22 : 242, y: 21)
            let button = try XCTUnwrap(strip.hitTest(point, with: nil) as? UIButton)
            XCTAssertEqual(button.accessibilityIdentifier, "quickFix.check")
            XCTAssertNotNil(button.configuration?.image)
            XCTAssertEqual(button.frame.width, 44)
            button.sendActions(for: .touchUpInside)
            XCTAssertEqual(taps, 1)
            for suggestion in correction {
                let word = try XCTUnwrap(strip.subviews.first { $0.accessibilityLabel == suggestion.displayText })
                XCTAssertFalse(word.frame.intersects(button.frame), "\(word.frame) and \(button.frame)")
                XCTAssertTrue(strip.hitTest(word.center, with: nil) === word)
            }
            strip.update(suggestions: correction, showsUndo: false, statusText: nil, quickFix: .review)
            strip.layoutIfNeeded()
            XCTAssertEqual(button.accessibilityIdentifier, "quickFix.review")
            XCTAssertNotNil(button.configuration?.image)
            XCTAssertEqual(button.frame.width, 44)
            XCTAssertTrue(strip.hitTest(point, with: nil) === button)
            strip.update(suggestions: [], showsUndo: false, statusText: nil, quickFix: .undo)
            strip.layoutIfNeeded()
            XCTAssertEqual(button.accessibilityIdentifier, "quickFix.undo")
            XCTAssertNotNil(button.configuration?.attributedTitle)
            strip.update(suggestions: [], showsUndo: false, statusText: nil, fullAccessHint: true, quickFix: .check)
            XCTAssertTrue(button.isHidden)
            strip.update(suggestions: [], showsUndo: false, statusText: nil, clipboard: .paste, quickFix: .check)
            XCTAssertTrue(button.isHidden)
        }
    }

    func testQuickFixUsesTheSplitGapWithoutNarrowingTheThreeSuggestions() throws {
        for key in [HexKeyPlacement.stripLeading, .stripTrailing] {
            let layout = KeyboardLayout(width: 667, orientation: .landscape, horizontalInset: 44,
                                        language: .russianPhonetic, hexPlacement: key, splitInLandscape: true)
            let mic = try XCTUnwrap(layout.key(.hex))
            for placement in [WordSuggestionPlacement.left, .right] {
                let old = layout.suggestionFrame(for: placement)
                let frame = layout.suggestionFrame(for: placement, reserving: 44)
                XCTAssertEqual(frame.width - 44, old.width, accuracy: 0.1)
                XCTAssertFalse(frame.intersects(mic.hitFrame))
                XCTAssertTrue(layout.stripHintBand.insetBy(dx: -0.1, dy: 0).contains(frame))
            }
        }
    }
}

extension FullKeyboardEngineTests {
    func testSplitSwipeOffersTheBestAlternativeUnderEitherThumb() throws {
        let oldPlacement = HexKeyPlacement.current
        defer { HexKeyPlacement.current = oldPlacement }
        let settings = FullKeyboardSettings(defaults: defaults)
        for side in [WordSuggestionPlacement.left, .right] {
            let field = FixtureTextTarget()
            field.autocapitalizationType = UITextAutocapitalizationType.none
            let view = russianSwipeView(field, split: true)
            settings.hexKeyOnLeft = side == .right
            settings.wordSuggestionPlacement = side
            view.syncPlacement(settings)
            view.layoutIfNeeded()
            swipe("кот", on: view.plane)
            view.layoutIfNeeded()
            let best = try XCTUnwrap(view.engine.swipedWord?.alternatives.first)
            let strip = view.stripView
            XCTAssertEqual(strip.frame.midX < view.bounds.midX, side == .left)
            XCTAssertFalse(strip.frame.intersects(view.hexKey.frame))
            let offset = strip.frame.width / 6
            let point = CGPoint(
                x: side == .left ? strip.frame.minX + offset : strip.frame.maxX - offset,
                y: strip.frame.midY
            )
            let button = try XCTUnwrap(view.hitTest(point, with: nil) as? UIControl)
            XCTAssertEqual(button.accessibilityLabel, best)
            button.sendActions(for: .touchUpInside)
            XCTAssertEqual(field.text.trimmingCharacters(in: .whitespaces), best)
        }
    }
}
