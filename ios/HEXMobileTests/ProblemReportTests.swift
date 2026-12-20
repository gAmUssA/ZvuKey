import XCTest
@testable import HEX

@MainActor
final class ProblemReportTests: XCTestCase {
    private let details = "ZvuKey 1.0.0 (3)\niPhone17,1 · iOS 18.0\nРусский (фонетика) (ЯВЕРТЫ)"

    func testDraftKeepsAllUserInputInsideBodyAndHasOnlyOneRecipient() throws {
        let example = "Щука + #%? &cc=extra@example.test\nBcc: someone@example.test\n👋"
        let draft = ProblemReport(message: example, details: details)
        let url = try XCTUnwrap(draft.mailURL)
        let parts = try XCTUnwrap(URLComponents(url: url, resolvingAgainstBaseURL: false))
        XCTAssertEqual(parts.scheme, "mailto")
        XCTAssertEqual(parts.path, "support@gamov.io")
        XCTAssertNil(parts.fragment)
        let items = try XCTUnwrap(parts.queryItems)
        XCTAssertEqual(items.map(\.name), ["subject", "body"])
        XCTAssertEqual(items.last?.value, "\(example)\n\n\(details)")
        XCTAssertTrue(url.absoluteString.contains("%2B"))
        XCTAssertFalse(url.absoluteString.contains("+"))
    }

    func testOptOutAndEmptyDraft() throws {
        var draft = ProblemReport(message: "  \n ", details: details)
        XCTAssertFalse(draft.hasMessage)
        XCTAssertNil(draft.mailURL)
        draft.message = "  Synthetic input\n"
        draft.includeDetails = false
        XCTAssertEqual(draft.body, "Synthetic input")
        let url = try XCTUnwrap(draft.mailURL)
        XCTAssertFalse(url.absoluteString.contains("iPhone"))
        XCTAssertFalse(url.absoluteString.contains("1.0.0"))
    }

    func testReportOnlyReadsLayoutPreferencesAndNeverGeneratesAnInstallID() throws {
        let suite = "zvukey.report.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        defaults.set("private fixture", forKey: "keyboard.learnedWords")
        defaults.set("synthetic transcript", forKey: "transcript")
        let settings = LanguageSettings(defaults: defaults)
        XCTAssertTrue(ProblemReport.configuredLayouts(settings: settings, automatic: .english).contains("QWERTY"))
        settings.keyboardLanguages = KeyboardPractice.featured
        settings.setLetterLayout(.yaverty, for: .russianPhonetic)
        let original = try XCTUnwrap(defaults.persistentDomain(forName: suite))
        let layouts = ProblemReport.configuredLayouts(settings: settings, automatic: .spanish)
        for expected in ["English", "QWERTY", "ЙЦУКЕН", "ЯВЕРТЫ", "транслит"] {
            XCTAssertTrue(layouts.contains(expected), layouts)
        }
        for excluded in ["private fixture", "synthetic transcript", "ЯШЕРТЫ", "Español"] {
            XCTAssertFalse(layouts.contains(excluded))
        }
        XCTAssertEqual(defaults.persistentDomain(forName: suite) as NSDictionary?, original as NSDictionary)
    }
}
