@testable import HEX
import XCTest

final class CompactUltraBudgetTests: XCTestCase {
    func testCompactResultHasItsOwnKeyboardBadge() throws {
        let result = try XCTUnwrap(DictationRecognizer(rawValue: "compactUltra"))
        XCTAssertEqual(result.name, "Compact Ultra")
        XCTAssertNotEqual(result, DictationEngine.parakeetUltra.recognizer)
    }

    @MainActor func testSettingsOnlyOverridesTheSmallKeyboardMessageForAnActiveTrial() throws {
        let date = Date(timeIntervalSince1970: 1000)
        let limit = 77 * KeyboardParakeetBudget.megabyte
        func line(
            _ compact: Bool, _ state: KeyboardParakeetSettings.KeyboardState? = nil,
            reason: KeyboardParakeetSettings.UnavailableReason? = nil
        ) -> String? {
            KeyboardParakeetStatus.multilingualLine(
                isDownloaded: true, takesLanguage: true, fitsKeyboard: false, compact: compact,
                keyboardState: state.map { ($0, date) }, reason: reason, keyboardLimit: limit, now: date
            )
        }
        XCTAssertEqual(line(false), KeyboardParakeetStatus.tooSmallLine(keyboardLimit: limit))
        XCTAssertTrue(try XCTUnwrap(line(true)).contains("Compact Ultra"))
        XCTAssertTrue(try XCTUnwrap(line(true, .preparing)).contains("Compact Ultra"))
        XCTAssertNotEqual(line(true, .unavailable, reason: .shortOfMemory), line(false))
        XCTAssertEqual(
            line(true, .unavailable, reason: .loadFailed), KeyboardParakeetStatus.unavailableLine(.loadFailed)
        )
    }

    func testCompactProjectContainsTheNoticeInBothProductsAndNoWeights() throws {
        let plugins = try XCTUnwrap(Bundle.main.builtInPlugInsURL)
        let keyboard = try XCTUnwrap(Bundle(url: plugins.appendingPathComponent("HEXKeyboard.appex")))
        let expected = ProcessInfo.processInfo.environment["ZVUKEY_EXPECT_COMPACT"].map { $0 == "1" }
            ?? CompactUltraModel.included
        for bundle in [Bundle.main, keyboard] {
            XCTAssertEqual(bundle.url(forResource: "CompactUltra-v1", withExtension: "txt") != nil, expected)
            XCTAssertNil(bundle.url(forResource: "Folded", withExtension: "mlmodelc"))
        }
    }

    func testCompactEligibilityDoesNotChangeNormalSelection() {
        let small = KeyboardParakeetPlan.multilingual(
            language: "ru-RU", downloaded: true, fitsKeyboardLimit: false
        )
        XCTAssertNil(small.modelChoice)
        XCTAssertEqual(small.compactUltraLanguage, "ru-RU")
        let excluded: [KeyboardParakeetPlan] = [
            .off, .twoLanguage, .tooSmall, .readyV2(language: "en-US"),
            .awaitingV2DownloadUsingUltra(language: "en-US"),
            .multilingual(language: "ru-RU", downloaded: false, fitsKeyboardLimit: true)
        ]
        for plan in excluded { XCTAssertNil(plan.compactUltraLanguage) }
    }

    func testLiveBudgetAndWindowEdges() {
        let mib = KeyboardParakeetBudget.megabyte
        XCTAssertFalse(CompactUltraBudget.canLoad(0))
        XCTAssertFalse(CompactUltraBudget.canLoad(48 * mib - 1))
        XCTAssertTrue(CompactUltraBudget.canLoad(48 * mib))
        XCTAssertFalse(CompactUltraBudget.canRetain(40 * mib - 1))
        XCTAssertTrue(CompactUltraBudget.canRetain(40 * mib))
        XCTAssertFalse(CompactUltraBudget.needsWindows(4.8))
        XCTAssertTrue(CompactUltraBudget.needsWindows(4.8 + 1.0 / 16000))
        XCTAssertFalse(CompactUltraBudget.accepts(.nan))
        XCTAssertFalse(CompactUltraBudget.accepts(0))
        XCTAssertTrue(CompactUltraBudget.accepts(90))
        XCTAssertFalse(CompactUltraBudget.accepts(90 + 1.0 / 16000))
    }
}
