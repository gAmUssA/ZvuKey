import UIKit
import XCTest
@testable import HEX

@MainActor
final class LocalDictationReportTests: XCTestCase {
    private let suite = "report.tests.\(UUID().uuidString)"
    private let document = UUID()
    private let appearance = UUID()
    private var defaults: UserDefaults!
    private var reports: LocalDictationReports!

    override func setUp() async throws {
        defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        reports = LocalDictationReports(defaults: defaults)
    }

    override func tearDown() async throws {
        defaults.removePersistentDomain(forName: suite)
    }

    private func field(visible: Bool = true, access: Bool = true, secure: Bool = false,
                       content: UITextContentType? = nil, keyboard: UIKeyboardType = .default,
                       named: Bool = true, appearance: UUID? = nil) -> AstraField {
        AstraField(appearance: appearance ?? self.appearance, document: named ? document : nil, visible: visible,
                   fullAccess: access, secure: secure, content: content, keyboard: keyboard,
                   lab: AstraDictation(defaults: defaults))
    }

    private func job(_ field: AstraField?, remote: Bool = false) -> KeyboardDictationFeedback? {
        .init(id: "private-job-id", field: field, remote: remote, reports: reports)
    }

    func testOptInIsPerRecordingAndStoresOnlyMeasuredFields() throws {
        let origin = field()
        XCTAssertFalse(reports.enabled)
        let old = try XCTUnwrap(job(origin))
        reports.enabled = true
        XCTAssertTrue(old.stop(in: origin))
        old.finish(in: origin, source: .keyboard, outcome: .recognized, recognizer: .parakeetV2)
        XCTAssertNil(reports.latest())

        let capture = try XCTUnwrap(job(origin))
        let stopped = ContinuousClock.now
        XCTAssertTrue(capture.stop(in: origin, available: 48 << 20, at: stopped))
        XCTAssertFalse(capture.stop(in: origin))
        capture.fallback = .memory
        capture.finish(in: origin, source: .keyboard, outcome: .recognized, recognizer: .appleSpeech,
                       at: stopped + .milliseconds(350))
        let report = try XCTUnwrap(reports.latest())
        XCTAssertEqual(report, .init(source: .keyboard, outcome: .recognized, recognizer: .appleSpeech,
                                     fallback: .memory, milliseconds: 350, freeMiB: 48))
        XCTAssertFalse(capture.finish(
            in: origin, source: .keyboard, outcome: .failed, recognizer: nil, retryEnglish: true
        ))
        let data = try XCTUnwrap(defaults.data(forKey: "keyboard.localReport.v1"))
        let contents = try XCTUnwrap(String(data: data, encoding: .utf8))
        for value in [appearance.uuidString, document.uuidString, "private-job-id", "transcript", "audio", "fileName"] {
            XCTAssertFalse(contents.contains(value))
        }
        let warm = try XCTUnwrap(job(origin))
        XCTAssertTrue(warm.stop(in: origin, available: .max))
        warm.finish(in: origin, source: .warm, outcome: .failed, recognizer: .gigaAMDev)
        let newer = try XCTUnwrap(reports.latest())
        XCTAssertNil(newer.freeMiB)
        XCTAssertEqual(newer.source, .warm)
        XCTAssertEqual(newer.outcome, .failed)
        XCTAssertNil(newer.fallback)
    }

    func testClearOffAndIncognitoInvalidatePendingWrites() throws {
        let origin = field()
        reports.enabled = true
        for change in ["clear", "off", "private"] {
            let pending = try XCTUnwrap(job(origin))
            pending.stop(in: origin)
            switch change {
            case "clear": reports.clear()
            case "off":
                reports.enabled = false
                XCTAssertNil(reports.ticket)
                reports.enabled = true
            default: defaults.set(true, forKey: KeyboardIncognito.key)
            }
            pending.finish(in: origin, source: .keyboard, outcome: .recognized, recognizer: .appleSpeech)
            defaults.set(false, forKey: KeyboardIncognito.key)
            XCTAssertNil(reports.latest())
        }
    }

    func testNoFeedbackForRestrictedDisappearingOrChangedFieldsAndRelay() throws {
        reports.enabled = true
        let origin = field()
        let blocked = [field(visible: false), field(access: false), field(secure: true), field(content: .username),
                       field(content: .emailAddress), field(content: .oneTimeCode), field(content: .telephoneNumber),
                       field(content: .creditCardNumber), field(keyboard: .URL), field(named: false)]
        XCTAssertNil(job(nil))
        XCTAssertNil(job(origin, remote: true))
        for other in blocked { XCTAssertNil(job(other)) }
        for other in blocked + [field(appearance: UUID())] {
            let pending = try XCTUnwrap(job(origin))
            pending.stop(in: origin)
            XCTAssertFalse(pending.check(other))
            XCTAssertFalse(pending.finish(in: origin, source: .keyboard, outcome: .noWords,
                                          recognizer: .gigaAMDev, retryEnglish: true))
        }
        defaults.set(true, forKey: KeyboardIncognito.key)
        XCTAssertNil(job(field()))
        XCTAssertNil(reports.latest())
    }

    func testSharingUsesExactlyThePreviewedDetails() {
        for fallback in LocalDictationReport.Fallback.allCases {
            let report = LocalDictationReport(source: .keyboard, outcome: .recognized, recognizer: .appleSpeech,
                                              fallback: fallback, milliseconds: 250, freeMiB: 32)
            XCTAssertEqual(report.rows.count, 6)
            let lines = report.shareText.components(separatedBy: "\n")
            XCTAssertEqual(lines.count, report.rows.count + 1)
            for (line, row) in zip(lines.dropFirst(), report.rows) {
                XCTAssertEqual(line, row.title + " — " + row.value)
            }
            XCTAssertTrue(report.shareText.contains("Apple Speech"))
            XCTAssertTrue(report.shareText.contains("250"))
            XCTAssertTrue(report.shareText.contains("32"))
        }
    }

    func testWarmFinishIsBoundedAndRequiresExplicitStop() throws {
        func finish(_ model: DictationRecognizer, error: Error? = GigaAMError.audibleEmpty,
                    requested: Bool = true, diagnostics: Bool = false) -> WarmDictationFinish? {
            WarmDictationFinish(jobID: "warm", at: 10, recognizer: model, error: error,
                                requested: requested, diagnostics: diagnostics)
        }
        XCTAssertNil(finish(.gigaAMDev, requested: false, diagnostics: true))
        XCTAssertNil(finish(.gigaAMDev, error: CancellationError(), diagnostics: true))
        XCTAssertNil(finish(.gigaAMDev, error: GigaAMError.noSpeech))
        XCTAssertNil(finish(.gigaAMDev, error: GigaAMError.decode))
        XCTAssertNil(finish(.gigaAM))
        XCTAssertNil(finish(.appleSpeech))
        let retry = try XCTUnwrap(finish(.gigaAMDev))
        XCTAssertTrue(retry.retryEnglish)
        XCTAssertNil(retry.outcome)
        XCTAssertNil(retry.recognizer)
        XCTAssertFalse(retry.fresh(at: 9))
        XCTAssertTrue(retry.fresh(at: 10))
        XCTAssertFalse(retry.fresh(at: 18))
        let empty = try XCTUnwrap(finish(.gigaAMDev, diagnostics: true))
        XCTAssertEqual(empty.recognizer, .gigaAMDev)
        XCTAssertEqual(empty.outcome, .noWords)
        XCTAssertEqual(finish(.parakeetV2, error: nil, diagnostics: true)?.outcome, .recognized)
        XCTAssertEqual(finish(.gigaAM, error: GigaAMError.load, diagnostics: true)?.outcome, .failed)
    }

    func testRetryRequiresFreshTapAndCannotOpenTheApp() {
        let model = KeyboardViewModel()
        var starts = 0
        model.configureFixture(snapshot: .init(state: .ready, heartbeat: 10, expiresAt: 30), now: 10)
        var valid = true
        model.onOpenURL = { _ in XCTFail("Retry must stay in the keyboard") }
        model.onEnglishOnce = { starts += 1 }
        model.offerEnglishRetry { valid }
        XCTAssertEqual(model.statusSlot, .dictationBlock(.retryEnglish))
        XCTAssertFalse(KeyboardDictationBlock.retryEnglish.opensHex)
        XCTAssertEqual(model.dictationBlock?.actionTitle, String(localized: "Try again in English"))
        model.dismissEnglishRetry()
        model.performDictationAction()
        XCTAssertEqual(starts, 0)
        model.offerEnglishRetry { valid }
        valid = false
        model.performDictationAction()
        XCTAssertEqual(starts, 0)
        XCTAssertNil(model.dictationBlock)
        model.offerEnglishRetry { false }
        XCTAssertNil(model.dictationBlock)
        model.offerEnglishRetry { true }
        model.performDictationAction()
        model.performDictationAction()
        XCTAssertEqual(starts, 1)
        XCTAssertNil(model.dictationBlock)
        model.hasFullAccess = false
        model.offerEnglishRetry { true }
        XCTAssertNil(model.dictationBlock)
    }

    func testBridgeRefreshWithdrawsRetryWhenItsFieldIsNoLongerEligible() {
        let model = KeyboardViewModel()
        model.configureFixture(snapshot: .init(state: .ready, heartbeat: 10, expiresAt: 30), now: 10)
        var eligible = true
        model.onEnglishOnce = { XCTFail("The old field cannot request a new recording") }
        model.offerEnglishRetry { eligible }
        XCTAssertEqual(model.dictationBlock, .retryEnglish)
        eligible = false
        model.applyBridgeState(
            hasFullAccess: true, snapshot: .init(state: .ready, heartbeat: 10, expiresAt: 30),
            isModelInstalled: true, style: .polished, now: 11, animated: false
        )
        XCTAssertNil(model.dictationBlock)
        model.performDictationAction()
    }

    func testEnglishOnceRequiresCaptureButNotTheSavedRussianModel() {
        let model = KeyboardViewModel()
        var starts = 0
        model.onEnglishOnce = { starts += 1 }
        for restriction in [KeyboardSelfDictation.Reason.memory, .webCapture] {
            model.opensHexReason = restriction
            XCTAssertFalse(model.offersEnglishOnce)
            model.startEnglishOnce()
        }
        XCTAssertEqual(starts, 0)
        model.opensHexReason = .gigaAM
        if #available(iOS 26.0, *) {
            XCTAssertTrue(model.offersEnglishOnce)
            model.startEnglishOnce()
            XCTAssertEqual(starts, 1)
        } else {
            XCTAssertFalse(model.offersEnglishOnce)
        }
    }

    func testBuildFifteenHasThreeLocalizedFeatures() throws {
        let current = try XCTUnwrap(WhatsNew.release(forAppVersion: "1.0.0", build: 15))
        XCTAssertEqual(current.id, "1.0.0+15")
        XCTAssertEqual(current.items.count, 3)
        XCTAssertEqual(current.items.map { String(localized: $0.title) }, [
            String(localized: "English once"), String(localized: "Try again in English"),
            String(localized: "Keyboard diagnostics")
        ])
        for item in current.items { XCTAssertNotNil(UIImage(systemName: item.symbol)) }
        XCTAssertEqual(WhatsNew.release(forAppVersion: "1.0.0", build: 14)?.minimumBuild, 13)
    }

    func testExpiryFutureDatesAndInvalidData() throws {
        reports.enabled = true
        let ticket = try XCTUnwrap(reports.ticket)
        let now = Date(timeIntervalSince1970: 100)
        let record = LocalDictationReport(source: .keyboard, outcome: .noWords, recognizer: .gigaAMDev,
                                          fallback: nil, milliseconds: 90, freeMiB: nil)
        XCTAssertTrue(reports.record(record, ticket: ticket, now: now))
        XCTAssertEqual(reports.latest(now: now), record)
        let key = "keyboard.localReport.v1"
        let data = try XCTUnwrap(defaults.data(forKey: key))
        XCTAssertNil(reports.latest(now: now.addingTimeInterval(86_400)))
        XCTAssertNil(defaults.object(forKey: key))
        XCTAssertTrue(reports.record(record, ticket: ticket, now: now))
        XCTAssertNil(reports.latest(now: now.addingTimeInterval(-1)))
        let original = try XCTUnwrap(String(data: data, encoding: .utf8))
        for (keyValue, invalid) in [
            ("\"version\":1", "\"version\":2"), ("gigaAMDev", "other"),
            ("\"milliseconds\":90", "\"milliseconds\":-1")
        ] {
            let changed = original.replacingOccurrences(of: keyValue, with: invalid)
            XCTAssertNotEqual(changed, original)
            defaults.set(Data(changed.utf8), forKey: key)
            XCTAssertNil(reports.latest(now: now))
        }
        defaults.set(Data([1, 2]), forKey: key)
        XCTAssertNil(reports.latest(now: now))
        XCTAssertFalse(reports.record(.init(source: .keyboard, outcome: .recognized, recognizer: nil,
                                            fallback: nil, milliseconds: 13, freeMiB: 32), ticket: ticket))
        XCTAssertFalse(reports.record(.init(source: .keyboard, outcome: .failed, recognizer: .gigaAMDev,
                                            fallback: nil, milliseconds: 2, freeMiB: -1), ticket: ticket))
        XCTAssertTrue(reports.record(record, ticket: ticket))
        reports.enabled = false
        XCTAssertNil(defaults.object(forKey: key))
        XCTAssertNil(reports.latest())
    }
}

extension LocalDictationReportTests {
    func testEnglishOnceTemporarilyHidesTheSavedLanguageAndTranslation() {
        let model = KeyboardViewModel()
        model.dictationLanguage = "ru-RU"
        model.translationTarget = "ja"
        model.configureFixture(snapshot: .init(state: .ready, heartbeat: 10, expiresAt: 30), now: 10)
        let saved = model.languageSummary
        XCTAssertEqual(model.translatingTo, "ja")
        XCTAssertNotNil(model.pasteChoice)
        model.setPendingCommand(.init(kind: .start, jobID: "one", sentAt: 10, englishOnce: true),
                                now: 10, animated: false)
        XCTAssertTrue(model.usingEnglishOnce)
        XCTAssertEqual(model.languageSummary, "English")
        for state in [KeyboardDictationState.starting, .recording, .transcribing] {
            model.configureFixture(snapshot: .init(
                state: state, heartbeat: 11, expiresAt: 30, jobID: "one", activeEnglishOnce: true
            ), now: 11)
            XCTAssertTrue(model.usingEnglishOnce)
            XCTAssertEqual(model.languageSummary, "English")
            XCTAssertNil(model.translatingTo)
            XCTAssertNil(model.pasteChoice)
            XCTAssertEqual(model.dictationLanguage, "ru-RU")
            XCTAssertEqual(model.translationTarget, "ja")
        }
        model.configureFixture(snapshot: .init(state: .ready, heartbeat: 12, expiresAt: 30), now: 12)
        XCTAssertFalse(model.usingEnglishOnce)
        XCTAssertEqual(model.languageSummary, saved)
        XCTAssertEqual(model.translatingTo, "ja")
        XCTAssertNotNil(model.pasteChoice)
    }

    func testEnglishIndicatorExpiresIfTheAppNeverAcknowledgesStart() {
        let model = KeyboardViewModel()
        model.dictationLanguage = "ru-RU"
        let ready = KeyboardSnapshot(state: .ready, heartbeat: 10, expiresAt: 30)
        model.configureFixture(snapshot: ready, now: 10)
        let saved = model.languageLabel
        model.setPendingCommand(.init(kind: .start, jobID: "one", sentAt: 10, englishOnce: true),
                                now: 10, animated: false)
        XCTAssertTrue(model.usingEnglishOnce)
        model.applyBridgeState(hasFullAccess: true, snapshot: ready, isModelInstalled: true, style: .polished,
                               now: 10 + KeyboardViewModel.commandAckTimeout + 0.1, animated: false)
        XCTAssertNil(model.pendingCommand)
        XCTAssertFalse(model.usingEnglishOnce)
        XCTAssertEqual(model.languageLabel, saved)
    }

    func testEnglishIndicatorClearsOnCancelFailureReplacementOrLostAccess() {
        let model = KeyboardViewModel()
        model.dictationLanguage = "ru-RU"
        let saved = model.languageLabel
        let english = KeyboardSnapshot(
            state: .recording, heartbeat: 11, expiresAt: 30, jobID: "one", activeEnglishOnce: true
        )
        model.configureFixture(snapshot: english, now: 11)
        XCTAssertTrue(model.usingEnglishOnce)
        model.setPendingCommand(.init(kind: .cancel, jobID: "one", sentAt: 12), now: 12, animated: false)
        XCTAssertFalse(model.usingEnglishOnce)
        for next in [
            KeyboardSnapshot(state: .failed, heartbeat: 12, expiresAt: 30, message: "Failure", messageAt: 12),
            KeyboardSnapshot(state: .recording, heartbeat: 12, expiresAt: 30, jobID: "two"),
            english.droppingOrphanedJob(at: 1000)
        ] {
            model.configureFixture(snapshot: english, now: 11)
            XCTAssertTrue(model.usingEnglishOnce)
            model.configureFixture(snapshot: next, now: 12)
            XCTAssertFalse(model.usingEnglishOnce)
            XCTAssertEqual(model.languageLabel, saved)
        }
        model.configureFixture(snapshot: english, now: 11)
        model.configureFixture(snapshot: english, now: 12, hasFullAccess: false)
        XCTAssertFalse(model.usingEnglishOnce)
    }
}
