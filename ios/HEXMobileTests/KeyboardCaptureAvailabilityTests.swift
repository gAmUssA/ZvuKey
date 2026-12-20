import XCTest
@testable import HEX

/// Simulate the page's capability message without opening the microphone.
final class KeyboardCaptureAvailabilityTests: XCTestCase {
    private var suite = ""
    private var defaults: UserDefaults!

    override func setUp() {
        super.setUp()
        suite = "KeyboardCaptureAvailabilityTests-\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suite)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suite)
        defaults = nil
        super.tearDown()
    }

    func testACaptureThatReportsTheAPIsMissingIsUnavailable() {
        XCTAssertTrue(KeyboardWebCaptureCapability(hasGetUserMedia: false, hasAudioContext: false).isUnavailable)
        XCTAssertTrue(KeyboardWebCaptureCapability(hasGetUserMedia: false, hasAudioContext: true).isUnavailable)
        XCTAssertTrue(KeyboardWebCaptureCapability(hasGetUserMedia: true, hasAudioContext: false).isUnavailable)
        XCTAssertFalse(KeyboardWebCaptureCapability.available.isUnavailable)
        XCTAssertFalse(KeyboardWebCaptureCapability(hasGetUserMedia: true, hasAudioContext: true).isUnavailable)
    }

    /// The page's verdict is kept for the next dictation tap and the next keyboard, and only for
    /// the iOS version it was taken on: an OS update lifts or adds restrictions, so it asks again.
    func testTheVerdictIsKeptInTheAppGroupForThisIOSVersionOnly() {
        let store = KeyboardCaptureAvailability(defaults: defaults)
        XCTAssertFalse(store.isUnavailable, "nothing recorded yet: unknown, so the keyboard tries")

        store.record(KeyboardWebCaptureCapability(hasGetUserMedia: false, hasAudioContext: false))
        XCTAssertTrue(KeyboardCaptureAvailability(defaults: defaults).isUnavailable)
        XCTAssertEqual(defaults.object(forKey: KeyboardCaptureAvailability.availableKey) as? Bool, false)
        let version = defaults.string(forKey: KeyboardCaptureAvailability.checkedOnKey)
        XCTAssertEqual(version, KeyboardCaptureAvailability.osVersion)

        store.record(.available)
        XCTAssertFalse(store.isUnavailable, "The next page can restore capture")

        store.record(KeyboardWebCaptureCapability(hasGetUserMedia: false, hasAudioContext: false), osVersion: "25.0")
        XCTAssertFalse(store.isUnavailable, "Ignore a different system version")

        store.forget()
        XCTAssertFalse(KeyboardCaptureAvailability(defaults: defaults).isUnavailable)
        XCTAssertFalse(KeyboardCaptureAvailability(defaults: nil).isUnavailable, "Unknown without an App Group")
    }

    func testMissingMicrophoneOffersToOpenZvuKey() {
        KeyboardCaptureAvailability(defaults: defaults).record(
            KeyboardWebCaptureCapability(hasGetUserMedia: false, hasAudioContext: false)
        )
        let selfDictation = KeyboardSelfDictation(defaults: defaults)
        XCTAssertEqual(
            selfDictation.handoffReason(osMajorVersion: 27, now: Date(), includeRecentHandoff: false),
            .webCapture,
            "the keyboard's own question says the microphone is gone"
        )
        XCTAssertFalse(selfDictation.dictatesItself(osMajorVersion: 27, now: Date()))

        let block = KeyboardDictationBlock.resolve(route: .opensHex(.webCapture), language: "en-US", osMajorVersion: 27)
        XCTAssertEqual(block, .webCapture)
        XCTAssertEqual(block?.line, String(localized: "Microphone unavailable in the keyboard"))
        XCTAssertEqual(block?.opensHex, true)
        let route = DictationRoute.resolve(
            hasFullAccess: true, isModelInstalled: true, isWarmAvailable: false, localAvailable: false,
            opensHexReason: selfDictation.handoffReason(osMajorVersion: 27, now: Date(), includeRecentHandoff: false)
        )
        XCTAssertEqual(route, .opensHex(.webCapture))
        XCTAssertFalse(route.dictatesInPlace)
        XCTAssertTrue(route.shouldPrepareCapture(reason: .webCapture))
        XCTAssertTrue(DictationRoute.needsModel.shouldPrepareCapture(reason: .webCapture))
        XCTAssertFalse(DictationRoute.needsModel.shouldPrepareCapture(reason: .speechModel))

        // With the APIs there, nothing changes: the keyboard dictates by itself again.
        KeyboardCaptureAvailability(defaults: defaults).record(.available)
        XCTAssertNil(
            KeyboardSelfDictation(defaults: defaults)
                .handoffReason(osMajorVersion: 27, now: Date(), includeRecentHandoff: false)
        )
    }

    @MainActor
    func testProbeStaysSilentUntilTapAndOnlyExplicitOpenLeavesTheKeyboard() throws {
        try XCTSkipIf(ProcessInfo.processInfo.operatingSystemVersion.majorVersion < KeyboardSelfDictation.firstVersion)
        let model = KeyboardViewModel()
        var opened: [URL] = []
        model.onOpenURL = { opened.append($0) }
        model.configureFixture(snapshot: .offline, now: 50_000)
        model.opensHexReason = .webCapture
        model.localDictationChanged(available: false, was: true, reason: .webCapture)
        XCTAssertNil(model.dictationBlock)
        XCTAssertFalse(model.dictationTapOpensHex)
        model.dictateWhereUnavailable()
        XCTAssertEqual(model.statusSlot, .dictationBlock(.webCapture))
        model.localDictationChanged(available: true, was: false, reason: nil)
        XCTAssertNil(model.dictationBlock)
        XCTAssertTrue(opened.isEmpty)

        model.dictateWhereUnavailable()
        model.openHexForDictationBlock()
        XCTAssertEqual(opened, [model.coldStartURL])
        XCTAssertNil(model.dictationBlock)
    }

    func testMissingWebAudioDoesNotOverrideFullAccessWarmAudioOrGigaAM() {
        let check = KeyboardCaptureAvailability(defaults: defaults)
        check.record(KeyboardWebCaptureCapability(hasGetUserMedia: true, hasAudioContext: false))
        let keyboard = KeyboardSelfDictation(defaults: defaults)
        XCTAssertEqual(keyboard.handoffReason(osMajorVersion: 18), .openedHex)
        let reason = keyboard.handoffReason(osMajorVersion: 26, hasMemoryToStart: false)
        XCTAssertEqual(reason, .webCapture)
        for access in [false, true] {
            let route = DictationRoute.resolve(
                hasFullAccess: access, isModelInstalled: true, isWarmAvailable: true,
                localAvailable: false, opensHexReason: reason
            )
            XCTAssertEqual(route, access ? .warm : .setUp)
            XCTAssertFalse(route.shouldPrepareCapture(reason: reason))
        }
        let settings = LanguageSettings(defaults: defaults)
        settings.gigaAMModel = .developer
        settings.chooseDictationLanguage("ru-RU")
        let gigaAM = keyboard.handoffReason(osMajorVersion: 26)
        XCTAssertEqual(gigaAM, .gigaAM)
        XCTAssertFalse(DictationRoute.opensHex(gigaAM).shouldPrepareCapture(reason: gigaAM))
    }
}
