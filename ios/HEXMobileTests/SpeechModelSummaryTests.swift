@testable import HEX
import XCTest

/// What Home and Settings › Dictation say about where speech is recognized.
final class SpeechModelSummaryTests: XCTestCase {
    private var suiteName = ""
    private var defaults: UserDefaults!

    override func setUp() async throws {
        suiteName = "hex.tests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
    }

    override func tearDown() async throws {
        defaults.removePersistentDomain(forName: suiteName)
    }

    func testTheKeyboardNamesOnlyAnEngineItCanUse() {
        XCTAssertEqual(route(gigaAM: .developer, devCopy: true), .inKeyboard("GigaAM Dev"))
        XCTAssertEqual(route(gigaAM: .developer), .opensApp, "selected in the app, no keyboard copy")
        XCTAssertEqual(route(gigaAM: .multilingual, devCopy: true), .opensApp, "a copy of Dev isn't Multilingual")
        XCTAssertEqual(route(devCopy: true), .inKeyboard("Apple Speech"), "a copy alone selects nothing")
        XCTAssertEqual(route(loaded: .parakeetUltra), .inKeyboard("Parakeet Ultra"))
        XCTAssertEqual(route(loaded: .parakeetV2), .inKeyboard("Parakeet V2"))
        XCTAssertEqual(route(needsApp: true, loaded: .parakeetUltra), .opensApp)
        XCTAssertEqual(KeyboardSpeechRoute(.init(picksOwnEngine: true)), .inKeyboard(nil))
        XCTAssertEqual(route(version: 18, gigaAM: .developer, devCopy: true), .opensApp)
    }

    func testBuild12PreferencesReadTheSameAndStayAsTheyWere() throws {
        let languages = LanguageSettings(defaults: defaults)
        languages.dictationLanguage = "ru-RU"
        languages.gigaAMModel = .developer
        languages.keyboardDevEnabled = true
        MultilingualParakeetSettings(defaults: defaults).isEnabled = true
        KeyboardParakeetSettings(defaults: defaults).isEnabled = false
        let before = try XCTUnwrap(defaults.persistentDomain(forName: suiteName)) as NSDictionary
        let expected: KeyboardSpeechRoute = ProcessInfo.processInfo.operatingSystemVersion.majorVersion >= 26
            ? .inKeyboard("GigaAM Dev") : .opensApp
        XCTAssertEqual(KeyboardSpeechRoute.current(defaults: defaults), expected)
        XCTAssertEqual(try XCTUnwrap(defaults.persistentDomain(forName: suiteName)) as NSDictionary, before)

        // A model the keyboard hasn't reported ready isn't named.
        languages.gigaAMModel = nil
        KeyboardParakeetSettings(defaults: defaults).isEnabled = true
        XCTAssertNotEqual(KeyboardSpeechRoute.current(defaults: defaults), .inKeyboard("Parakeet Ultra"))
    }

    func testHomeNamesTheModelAndWhereItRuns() {
        let ready = SpeechModelActivity.ready("GigaAM Dev")
        let local = ready.homeLine(active: "GigaAM Dev", remote: nil)
        XCTAssertTrue(local.contains("GigaAM Dev"))
        XCTAssertTrue(local.contains("iPhone"))
        let remote = ready.homeLine(active: "GigaAM Dev", remote: "My relay")
        XCTAssertTrue(remote.contains("My relay"))
        XCTAssertFalse(remote.contains("iPhone"), "never says on-device while recordings leave it")
        let waiting = SpeechModelActivity.preparing(model: "Parakeet Ultra", step: "Step", fraction: nil)
        XCTAssertEqual(waiting.homeLine(active: "GigaAM Dev", remote: nil), waiting.title)
        XCTAssertEqual(SpeechModelActivity.needed.homeLine(active: "Local speech", remote: nil),
                       SpeechModelActivity.needed.title)
    }

    private func route(
        version: Int = 26, gigaAM: GigaAMModel? = nil, devCopy: Bool = false, needsApp: Bool = false,
        loaded: KeyboardParakeetPlan.Model? = nil
    ) -> KeyboardSpeechRoute {
        KeyboardSpeechRoute(.init(
            osMajorVersion: version, gigaAM: gigaAM, hasDevCopy: devCopy, needsApp: needsApp, loadedModel: loaded
        ))
    }
}
