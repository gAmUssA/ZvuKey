import XCTest
@testable import HEX

@MainActor
final class KeyboardFirstTests: XCTestCase {
    private let suite = "zvukey.welcome.\(UUID().uuidString)"
    private var defaults: UserDefaults!

    override func setUp() async throws {
        defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
    }

    override func tearDown() async throws {
        defaults.removePersistentDomain(forName: suite)
    }

    func testStartTypingSkipsSpeechAcrossLaunches() {
        let first = OnboardingProgress.decideLaunchPage(defaults: defaults, alreadySetUp: { false })
        XCTAssertEqual(first, .keyboard)
        XCTAssertTrue(OnboardingProgress.defersSpeech(page: .keyboard, defaults: defaults))
        OnboardingProgress.save(.keyboard, defaults: defaults)
        OnboardingProgress.complete(typingOnly: true, defaults: defaults)
        XCTAssertNil(OnboardingProgress.decideLaunchPage(defaults: defaults))
        XCTAssertTrue(OnboardingProgress.defersSpeech(page: nil, defaults: defaults))
        XCTAssertNil(defaults.string(forKey: OnboardingProgress.pageKey))
    }

    func testWorkingKeyboardAndMicrophoneFromBeforeOnboardingSkipTheWelcome() {
        let page = OnboardingProgress.decideLaunchPage(defaults: defaults, alreadySetUp: { true })
        XCTAssertNil(page)
        XCTAssertTrue(defaults.bool(forKey: OnboardingProgress.completedKey))
        XCTAssertFalse(OnboardingProgress.defersSpeech(page: page, defaults: defaults))
    }

    func testEarlierCompletedInstallKeepsVoice() {
        defaults.set(true, forKey: OnboardingProgress.completedKey)
        let page = OnboardingProgress.decideLaunchPage(defaults: defaults)
        XCTAssertNil(page)
        XCTAssertFalse(OnboardingProgress.defersSpeech(page: page, defaults: defaults))
    }

    func testInterruptedVoiceSetupResumesOnTheSamePage() {
        OnboardingProgress.complete(typingOnly: true, defaults: defaults)
        for page in OnboardingPage.allCases where page != .keyboard {
            OnboardingProgress.save(page, defaults: defaults)
            XCTAssertEqual(OnboardingProgress.decideLaunchPage(defaults: defaults), page)
            XCTAssertFalse(OnboardingProgress.defersSpeech(page: page, defaults: defaults))
        }
        OnboardingProgress.complete(defaults: defaults)
        XCTAssertFalse(OnboardingProgress.defersSpeech(page: nil, defaults: defaults))
    }
}
