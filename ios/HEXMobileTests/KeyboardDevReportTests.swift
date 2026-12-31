import Foundation
@testable import HEX
import Testing
import UIKit

@MainActor
struct KeyboardDevReportTests {
    private let timing = KeyboardDevTiming(reusedVerification: true, verificationMS: 1, loadingMS: 3, recognitionMS: 68)

    @Test
    func legacyReportsAndNonDevTurnsKeepTheirOriginalShape() throws {
        let old = Data("""
        {"source":"keyboard","outcome":"recognized","recognizer":"gigaAMDev","milliseconds":188,"freeMiB":44}
        """.utf8)
        var report = try JSONDecoder().decode(LocalDictationReport.self, from: old)
        #expect(report.isValid)
        #expect(report.devTiming == nil)
        #expect(report.rows.count == 5)
        let legacy = try JSONEncoder().encode(report)
        let oldJSON = try #require(String(data: legacy, encoding: .utf8))
        #expect(!oldJSON.contains("devTiming"))

        report.devTiming = timing
        let data = try JSONEncoder().encode(report)
        #expect(try JSONDecoder().decode(LocalDictationReport.self, from: data) == report)
        let object = try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])
        let details = try #require(object["devTiming"] as? [String: Any])
        #expect(Set(details.keys) == ["reusedVerification", "verificationMS", "loadingMS", "recognitionMS"])
        #expect(report.rows.count == 8)
        #expect(report.shareText.contains(String(localized: "Reused · \(1) ms")))
        for row in report.rows { #expect(report.shareText.contains(row.title + " — " + row.value)) }
        report.devTiming = KeyboardDevTiming(
            reusedVerification: true, verificationMS: 0, loadingMS: 3, recognitionMS: 68
        )
        #expect(report.shareText.contains(String(localized: "Reused · <1 ms")))
        report.devTiming = KeyboardDevTiming(
            reusedVerification: false, verificationMS: 100, loadingMS: 3, recognitionMS: 68
        )
        #expect(report.shareText.contains(String(localized: "Full · \(100) ms")))
    }

    @Test
    func upgradesTheReportWithoutResettingItsExpiryOrConsent() throws {
        let suite = "DevUpgrade.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let reports = LocalDictationReports(defaults: defaults)
        reports.enabled = true
        let ticket = try #require(reports.ticket)
        let key = "keyboard.localReport.v1"
        let date = Date(timeIntervalSinceReferenceDate: 500)
        let old = LocalDictationReport(
            source: .keyboard, outcome: .recognized, recognizer: .gigaAMDev,
            fallback: nil, milliseconds: 103, freeMiB: 35
        )
        let legacy = Data("""
        {"version":1,"consent":"\(ticket.uuidString)","recordedAt":500,
        "report":{"source":"keyboard","outcome":"recognized","recognizer":"gigaAMDev","milliseconds":103,"freeMiB":35}}
        """.utf8)
        defaults.set(legacy, forKey: key)
        #expect(reports.latest(now: date.addingTimeInterval(10)) == old)
        let data = try #require(defaults.data(forKey: key))
        let updated = try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])
        #expect(updated["version"] as? Int == 1)
        #expect(updated["schema_version"] as? Int == 2)
        #expect(updated["consent"] as? String == ticket.uuidString)
        #expect(updated["recordedAt"] as? Double == date.timeIntervalSinceReferenceDate)
        #expect(reports.latest(now: date.addingTimeInterval(86400)) == nil)

        var next = old
        next.devTiming = timing
        #expect(reports.record(next, ticket: ticket, now: date))
        let encoded = try #require(defaults.data(forKey: key))
        let object = try #require(JSONSerialization.jsonObject(with: encoded) as? [String: Any])
        #expect(object["schema_version"] as? Int == 2)
        for version in [nil, 1, 3] {
            var inconsistent = object
            inconsistent["schema_version"] = version
            try defaults.set(JSONSerialization.data(withJSONObject: inconsistent), forKey: key)
            #expect(reports.latest(now: date) == nil)
        }
        defaults.set(legacy, forKey: key)
        reports.clear()
        defaults.set(legacy, forKey: key)
        #expect(reports.latest(now: date) == nil)
    }

    @Test
    func rejectsUnrelatedOrImpossibleBreakdowns() {
        func valid(
            _ source: LocalDictationReport.Source = .keyboard,
            model: DictationRecognizer = .gigaAMDev,
            outcome: LocalDictationReport.Outcome = .recognized,
            fallback: LocalDictationReport.Fallback? = nil,
            duration: Int = 72
        ) -> Bool {
            LocalDictationReport(
                source: source, outcome: outcome, recognizer: model, fallback: fallback,
                milliseconds: duration, freeMiB: nil, devTiming: timing
            ).isValid
        }
        #expect(valid())
        #expect(!valid(.warm))
        #expect(!valid(model: .appleSpeech))
        #expect(!valid(outcome: .failed))
        #expect(!valid(outcome: .noWords))
        #expect(!valid(fallback: .memory))
        #expect(!valid(duration: 71))
        #expect(!valid(duration: -1))
        #expect(!valid(duration: Int.max))
        for value in [-1, Int.max] {
            for position in 0 ..< 3 {
                var times = [0, 0, 0]
                times[position] = value
                let invalid = KeyboardDevTiming(
                    reusedVerification: false, verificationMS: times[0], loadingMS: times[1], recognitionMS: times[2]
                )
                #expect(!invalid.fits(within: 100))
            }
        }
    }

    @Test
    func consentAndTheOriginalFieldAreRequiredForEveryStage() throws {
        let suite = "DevReport.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let reports = LocalDictationReports(defaults: defaults)
        let origin = AstraField(
            appearance: UUID(), document: UUID(), visible: true, fullAccess: true, secure: false,
            content: nil, keyboard: .default, lab: AstraDictation(defaults: defaults)
        )
        let start = ContinuousClock.now
        func job() throws -> KeyboardDictationFeedback {
            let feedback = try #require(KeyboardDictationFeedback(
                id: "private", field: origin, remote: false, reports: reports
            ))
            #expect(!feedback.canMeasureDev)
            #expect(feedback.stop(in: origin, available: 40 << 20, at: start))
            return feedback
        }
        func finish(_ feedback: KeyboardDictationFeedback) {
            feedback.devTiming = timing
            feedback.finish(in: origin, source: .keyboard, outcome: .recognized, recognizer: .gigaAMDev,
                            at: start + .milliseconds(120))
            #expect(!feedback.canMeasureDev)
        }
        let off = try job()
        reports.enabled = true
        #expect(!off.canMeasureDev)
        finish(off)
        #expect(reports.latest() == nil)
        let success = try job()
        #expect(success.canMeasureDev)
        finish(success)
        #expect(reports.latest()?.devTiming == timing)
        for reason in ["cleared", "disabled", "incognito", "field"] {
            reports.enabled = true
            reports.clear()
            let pending = try job()
            #expect(pending.canMeasureDev)
            switch reason {
            case "cleared": reports.clear()
            case "disabled": reports.enabled = false
            case "incognito": defaults.set(true, forKey: KeyboardIncognito.key)
            default: #expect(!pending.check(nil))
            }
            #expect(!pending.canMeasureDev)
            finish(pending)
            defaults.set(false, forKey: KeyboardIncognito.key)
            #expect(reports.latest() == nil)
        }
    }
}
