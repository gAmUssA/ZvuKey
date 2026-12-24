import XCTest
@testable import HEX

final class CompactUltraBudgetTests: XCTestCase {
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
        XCTAssertTrue(CompactUltraBudget.needsWindows(4.8 + 1.0 / 16_000))
    }
}
