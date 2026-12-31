import Foundation
@testable import HEX
import XCTest

@MainActor
final class GuidedDictationTests: XCTestCase {
    private let suite = "guide.tests.\(UUID().uuidString)"
    private let start = Date(timeIntervalSinceReferenceDate: 8000)
    private var defaults: UserDefaults!
    private var reports: LocalDictationReports!
    private var relay: AstraDictation!
    private var guide: GuidedDictation!

    override func setUp() async throws {
        defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        reports = LocalDictationReports(defaults: defaults)
        let url = try XCTUnwrap(URL(string: "https://relay.example.ts.net/v1/dictate"))
        relay = AstraDictation(defaults: defaults, relay: url)
        guide = GuidedDictation(reports: reports, relay: relay, shared: true)
    }

    override func tearDown() async throws {
        defaults.removePersistentDomain(forName: suite)
    }

    private func result(
        _ milliseconds: Int = 250,
        source: LocalDictationReport.Source = .keyboard,
        model: DictationRecognizer? = .gigaAMDev,
        fallback: LocalDictationReport.Fallback? = nil,
        outcome: LocalDictationReport.Outcome = .recognized,
        memory: Int? = 42
    ) -> LocalDictationReport {
        .init(source: source, outcome: outcome, recognizer: model, fallback: fallback,
              milliseconds: milliseconds, freeMiB: memory)
    }

    private func at(_ seconds: TimeInterval) -> Date { start.addingTimeInterval(seconds) }

    private func record(_ result: LocalDictationReport, at seconds: TimeInterval) throws {
        let ticket = try XCTUnwrap(reports.ticket)
        XCTAssertTrue(reports.record(result, ticket: ticket, now: at(seconds)))
    }

    func testStandaloneIncognitoAndRelayDoNotAskForReports() {
        var standalone = GuidedDictation(reports: reports, relay: relay, shared: false)
        standalone.start(now: start)
        XCTAssertEqual(standalone.step, .noGroup)
        defaults.set(true, forKey: KeyboardIncognito.key)
        guide.start(now: start)
        XCTAssertEqual(guide.step, .incognito)
        defaults.set(false, forKey: KeyboardIncognito.key)
        relay.isEnabled = true
        guide.start(now: start)
        XCTAssertEqual(guide.step, .relay)
        XCTAssertNil(guide.deadline)
        XCTAssertFalse(reports.enabled)
    }

    func testSetupNeverOptsInOrChangesTheModel() {
        typealias Sample = GuidedDictation.Sample
        XCTAssertEqual(Sample(locale: Locale(identifier: "ru_US")).rawValue, "Встретимся у станции в шесть.")
        XCTAssertEqual(Sample(locale: Locale(identifier: "en_RU")).rawValue, "Meet me at the station at six.")
        XCTAssertEqual(Sample(locale: Locale(identifier: "uk_UA")).rawValue, "Зустрінемося біля станції о шостій.")
        XCTAssertEqual(Sample(locale: Locale(identifier: "en_UA")), .english)
        XCTAssertEqual(Sample(locale: Locale(identifier: "zh-Hans")), .english)
        XCTAssertEqual(guide.step, .needsConsent)
        guide.start(now: start)
        XCTAssertNil(guide.deadline)
        XCTAssertNil(defaults.persistentDomain(forName: suite)?.first)
        KeyboardPackSettings(.tinyASR, defaults: defaults).language = .ukrainian
        reports.enabled = true
        let before = defaults.persistentDomain(forName: suite) as NSDictionary?
        guide.refresh(now: start)
        XCTAssertEqual(guide.step, .ready)
        guide.start(now: start)
        XCTAssertEqual(guide.step, .waiting)
        guide.cancel()
        XCTAssertEqual(guide.step, .ready)
        XCTAssertNil(guide.deadline)
        XCTAssertEqual(before, defaults.persistentDomain(forName: suite) as NSDictionary?)
    }

    func testOnlyNewResultsCountAndConfirmationPinsThePreview() throws {
        reports.enabled = true
        try record(result(999), at: -1)
        guide.start(now: start)
        guide.refresh(now: at(1))
        XCTAssertEqual(guide.step, .waiting)
        try record(result(821), at: 0)
        guide.refresh(now: at(2))
        XCTAssertEqual(guide.step, .waiting)
        let first = result(712)
        try record(first, at: 3)
        guide.confirm(now: at(4))
        XCTAssertEqual(guide.step, .waiting)
        guide.refresh(now: at(5))
        XCTAssertEqual(guide.step, .review(first))
        try record(result(360), at: 6)
        guide.start(now: at(7))
        XCTAssertEqual(guide.step, .review(first))
        guide.confirm(now: at(8))
        XCTAssertTrue(guide.isSecond)
        guide.refresh(now: at(9))
        XCTAssertEqual(guide.step, .waiting)
        let second = result(183, memory: nil)
        try record(second, at: 10)
        guide.refresh(now: at(11))
        XCTAssertEqual(guide.step, .review(second))
        guide.confirm(now: at(12))
        let compared = GuidedDictation.Comparison(first: first, second: second)
        XCTAssertEqual(guide.step, .finished(compared))
        XCTAssertEqual(compared.difference, -529)
        XCTAssertEqual(reports.latest(now: at(13)), second)
        XCTAssertEqual(defaults.persistentDomain(forName: suite)?.count, 2)
        guide.cancel()
        XCTAssertFalse(guide.isSecond)
        XCTAssertEqual(guide.step, .ready)
        XCTAssertEqual(reports.latest(now: at(14)), second)
    }

    func testFailedUnrelatedAndEmptyResultsCanBeRetriedIndividually() throws {
        reports.enabled = true
        guide.start(now: start)
        for (index, failure) in [result(outcome: .failed), result(model: nil, outcome: .noWords)].enumerated() {
            let offset = TimeInterval(index * 10)
            try record(failure, at: offset + 1)
            guide.refresh(now: at(offset + 2))
            guide.confirm(now: at(offset + 3))
            XCTAssertEqual(guide.step, .review(failure))
            guide.retry(now: at(offset + 4))
            guide.refresh(now: at(offset + 5))
            XCTAssertEqual(guide.step, .waiting)
            XCTAssertEqual(guide.isSecond, index == 1)
            try record(result(130), at: offset + 6)
            guide.refresh(now: at(offset + 7))
            guide.confirm(now: at(offset + 8))
        }
        XCTAssertEqual(guide.step, .finished(.init(first: result(130), second: result(130))))
        guide.cancel()
        guide.start(now: at(21))
        try record(result(424), at: 22)
        guide.refresh(now: at(23))
        guide.retry(now: at(24))
        guide.refresh(now: at(25))
        XCTAssertEqual(guide.step, .waiting)
        XCTAssertFalse(guide.isSecond)
    }

    func testTimingDifferenceNeedsTheSameSuccessfulRecognitionPath() {
        func difference(_ other: LocalDictationReport) -> Int? {
            GuidedDictation.Comparison(first: result(), second: other).difference
        }
        XCTAssertEqual(difference(result(480)), 230)
        XCTAssertEqual(difference(result()), 0)
        XCTAssertEqual(difference(result(210)), -40)
        XCTAssertNil(difference(result(source: .warm)))
        XCTAssertNil(difference(result(model: .appleSpeech)))
        XCTAssertNil(difference(result(fallback: .loading)))
        XCTAssertNil(difference(result(outcome: .failed)))
        XCTAssertNil(GuidedDictation.Comparison(first: result(outcome: .noWords), second: result()).difference)
        let fallback = result(model: .appleSpeech, fallback: .memory)
        XCTAssertEqual(GuidedDictation.Comparison(first: fallback, second: fallback).difference, 0)
    }

    func testKeyboardFeedbackProvidesTheActualOutcomeAndAvailableMemory() throws {
        reports.enabled = true
        let field = AstraField(appearance: UUID(), document: UUID(), visible: true, fullAccess: true,
                               secure: false, content: nil, keyboard: .default, lab: relay)
        let job = try XCTUnwrap(KeyboardDictationFeedback(id: "example", field: field, remote: false, reports: reports))
        guide.start(now: Date().addingTimeInterval(-1))
        let stop = ContinuousClock.now
        XCTAssertTrue(job.stop(in: field, available: 42 << 20, at: stop))
        job.fallback = .memory
        job.finish(in: field, source: .keyboard, outcome: .recognized, recognizer: .appleSpeech,
                   at: stop + .milliseconds(417))
        guide.refresh()
        XCTAssertEqual(guide.step, .review(result(417, model: .appleSpeech, fallback: .memory)))
        reports.clear()
        guide.retry()
        XCTAssertEqual(guide.step, .ready)
    }

    func testRevocationOrSwitchingToRemoteClearsBothAttempts() throws {
        reports.enabled = true
        for (reason, expected) in [
            ("clear", GuidedDictation.Step.ready), ("off", .needsConsent), ("offOn", .ready),
            ("incognito", .incognito), ("relay", .relay)
        ] {
            guide.start(now: start)
            let ticket = try XCTUnwrap(reports.ticket)
            try record(result(), at: 1)
            guide.refresh(now: at(2))
            guide.confirm(now: at(3))
            try record(result(120), at: 4)
            guide.refresh(now: at(5))
            XCTAssertTrue(guide.isSecond)
            switch reason {
            case "clear": reports.clear()
            case "off": reports.enabled = false
            case "offOn":
                reports.enabled = false
                reports.enabled = true
                try record(result(90), at: 6)
                XCTAssertNil(reports.latest(after: start, ticket: ticket, now: at(7)))
            case "incognito": defaults.set(true, forKey: KeyboardIncognito.key)
            default: relay.isEnabled = true
            }
            guide.confirm(now: at(8))
            XCTAssertEqual(guide.step, expected, reason)
            XCTAssertNil(guide.deadline, reason)
            XCTAssertFalse(guide.isSecond, reason)
            reports.enabled = true
            reports.clear()
            defaults.set(false, forKey: KeyboardIncognito.key)
            relay.isEnabled = false
        }
    }

    func testExpiryClockChangeAndInvalidEntriesNeverYieldAPair() throws {
        reports.enabled = true
        guide.start(now: start)
        XCTAssertEqual(guide.deadline, at(600))
        try record(result(), at: 3)
        guide.refresh(now: at(2))
        XCTAssertEqual(guide.step, .waiting)
        let ticket = try XCTUnwrap(reports.ticket)
        XCTAssertFalse(reports.record(result(-1), ticket: ticket, now: at(4)))
        XCTAssertFalse(reports.record(result(model: nil), ticket: ticket, now: at(4)))
        try record(result(), at: 5)
        guide.refresh(now: at(6))
        guide.confirm(now: at(7))
        guide.refresh(now: at(6))
        XCTAssertEqual(guide.step, .expired)
        XCTAssertFalse(guide.isSecond)
        guide.start(now: start)
        guide.refresh(now: at(599))
        XCTAssertEqual(guide.step, .review(result()))
        guide.confirm(now: at(600))
        XCTAssertEqual(guide.step, .expired)
        XCTAssertNil(guide.deadline)
        XCTAssertNil(reports.latest(after: start, ticket: ticket, now: at(5 + LocalDictationReports.lifetime)))
    }
}
