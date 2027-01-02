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
        XCTAssertEqual(KeyboardSpeechRoute.resolve(.init(picksOwnEngine: true)), .inKeyboard(nil))
        XCTAssertEqual(route(version: 18, gigaAM: .developer, devCopy: true), .opensApp)
    }

    func testCompactUltraRequiresAReadyMultilingualKeyboardAndHonorsAnOverride() {
        let keyboard = KeyboardParakeetSettings(defaults: defaults)
        var state = KeyboardSpeechRoute.snapshot(defaults: defaults, devCopyReady: false, compactAvailable: true)
        XCTAssertFalse(state.compactReady)
        keyboard.recordKeyboardLoad(multilingual: false, compact: false)
        state = KeyboardSpeechRoute.snapshot(defaults: defaults, devCopyReady: false, compactAvailable: true)
        XCTAssertFalse(state.compactReady)
        keyboard.recordKeyboardLoad(multilingual: true, compact: true)
        state = KeyboardSpeechRoute.snapshot(defaults: defaults, devCopyReady: false, compactAvailable: true)
        state.osMajorVersion = 26
        XCTAssertEqual(state.active(warm: false), .inKeyboard("Compact Ultra"))
        XCTAssertEqual(state.active(warm: true), .warmSession)
        state.pack = KeyboardPackChoice(model: .tinyASR, language: .russian)
        XCTAssertEqual(state.active(warm: false), .inKeyboard("TinyASR Lite · " + KeyboardPackLanguage.russian.name))
        XCTAssertFalse(KeyboardSpeechRoute.snapshot(defaults: defaults, devCopyReady: false).compactReady)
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
        XCTAssertEqual(currentRoute(), expected)
        XCTAssertEqual(try XCTUnwrap(defaults.persistentDomain(forName: suiteName)) as NSDictionary, before)

        // A model the keyboard hasn't reported ready isn't named.
        languages.gigaAMModel = nil
        KeyboardParakeetSettings(defaults: defaults).isEnabled = true
        XCTAssertNotEqual(currentRoute(), .inKeyboard("Parakeet Ultra"))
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

    func testUnavailableKeyboardMicrophoneRequiresTheAppForBothEngines() {
        let languages = LanguageSettings(defaults: defaults)
        languages.dictationLanguage = "ru-RU"
        languages.keyboardDevEnabled = true
        let capture = KeyboardCaptureAvailability(defaults: defaults)
        capture.record(.init(hasGetUserMedia: false, hasAudioContext: true))
        XCTAssertEqual(currentRoute(), .opensApp)
        languages.gigaAMModel = .developer
        XCTAssertEqual(currentRoute(), .opensApp)
        capture.record(KeyboardWebCaptureCapability(hasGetUserMedia: true, hasAudioContext: true))
        if #available(iOS 26, *) {
            XCTAssertEqual(currentRoute(), .inKeyboard("GigaAM Dev"))
        }
    }

    private func currentRoute() -> KeyboardSpeechRoute {
        KeyboardSpeechRoute.snapshot(defaults: defaults, devCopyReady: true).active(warm: false)
    }

    func testPreviewsUseTheCandidateWithoutChangingSavedPreferences() throws {
        let languages = LanguageSettings(defaults: defaults)
        languages.dictationLanguage = "ru-RU"
        languages.gigaAMModel = .multilingual
        languages.keyboardDevEnabled = true
        let before = try XCTUnwrap(defaults.persistentDomain(forName: suiteName)) as NSDictionary
        var snapshot = KeyboardSpeechRoute.snapshot(defaults: defaults, devCopyReady: true)
        snapshot.osMajorVersion = 26
        XCTAssertEqual(snapshot.active(warm: true), .warmSession)
        XCTAssertEqual(snapshot.active(warm: false), .opensApp)
        XCTAssertEqual(snapshot.preview(for: nil), .inKeyboard("Apple Speech"))
        XCTAssertEqual(snapshot.preview(for: .developer), .inKeyboard("GigaAM Dev"))
        XCTAssertEqual(snapshot.preview(for: .multilingual), .opensApp)
        XCTAssertEqual(snapshot.gigaAM, .multilingual)
        XCTAssertEqual(try XCTUnwrap(defaults.persistentDomain(forName: suiteName)) as NSDictionary, before)

        let missing = KeyboardSpeechRoute.snapshot(defaults: defaults, devCopyReady: false)
        XCTAssertEqual(missing.preview(for: .developer), .opensApp, "Opt-in alone is insufficient")
        languages.setEnglishOnly(true)
        let paused = KeyboardSpeechRoute.snapshot(defaults: defaults, devCopyReady: true)
        XCTAssertNil(paused.gigaAM)
        XCTAssertEqual(languages.gigaAMModel, .multilingual)
        XCTAssertTrue(languages.englishOnly)
    }

    func testKeyboardPreviewsRespectCurrentLimits() {
        var state = KeyboardSpeechRoute.State(osMajorVersion: 18, hasDevCopy: true)
        XCTAssertEqual(state.preview(for: .developer), .opensApp)
        state.osMajorVersion = 26
        state.needsApp = true
        state.languageUnavailable = true
        XCTAssertEqual(state.preview(for: nil), .languageUnavailable)
        XCTAssertEqual(state.preview(for: .developer), .inKeyboard("GigaAM Dev"))
        state.verifyingCopy = true
        XCTAssertEqual(state.preview(for: .developer), .verifyingCopy)
        XCTAssertEqual(state.preview(for: .multilingual), .opensApp)
        state.verifyingCopy = false
        state.hasDevCopy = false
        let opens = KeyboardSpeechRoute.opensApp.label
        XCTAssertNotEqual(state.detail(for: .developer, canShareDev: true), opens)
        XCTAssertEqual(state.detail(for: .developer, canShareDev: false), opens)
        state.captureUnavailable = true
        XCTAssertEqual(state.detail(for: .developer, canShareDev: true), opens)
        state.hasDevCopy = true
        XCTAssertEqual(state.preview(for: .developer), .opensApp)
    }

    private func route(
        version: Int = 26, gigaAM: GigaAMModel? = nil, devCopy: Bool = false, needsApp: Bool = false,
        loaded: KeyboardParakeetPlan.Model? = nil
    ) -> KeyboardSpeechRoute {
        KeyboardSpeechRoute.resolve(.init(
            osMajorVersion: version, gigaAM: gigaAM, hasDevCopy: devCopy, needsApp: needsApp, loadedModel: loaded
        ))
    }
}
