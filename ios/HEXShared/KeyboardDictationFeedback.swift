import Foundation

/// A warm stop can acknowledge this job without replying with a transcript.
nonisolated struct WarmDictationFinish: Equatable, Codable, Sendable {
    let jobID: String
    let finishedAt: TimeInterval
    let retryEnglish: Bool
    private let outcomeID: String?
    private let recognizerID: String?

    var outcome: LocalDictationReport.Outcome? { outcomeID.flatMap(LocalDictationReport.Outcome.init(rawValue:)) }
    var recognizer: DictationRecognizer? { recognizerID.flatMap(DictationRecognizer.init(rawValue:)) }

    init?(jobID: String, at finishedAt: TimeInterval, recognizer: DictationRecognizer?, error: Error?,
          requested: Bool, diagnostics: Bool) {
        guard requested, !(error is CancellationError) else { return nil }
        let retry = recognizer == .gigaAMDev && error as? GigaAMError == .audibleEmpty
        guard retry || diagnostics else { return nil }
        self.jobID = jobID
        self.finishedAt = finishedAt
        retryEnglish = retry
        outcomeID = diagnostics ? LocalDictationReport.Outcome.result(error).rawValue : nil
        recognizerID = diagnostics ? recognizer?.rawValue : nil
    }

    func fresh(at now: TimeInterval) -> Bool { (0..<8).contains(now - finishedAt) }
}

extension LocalDictationReport.Outcome {
    nonisolated static func result(_ error: Error?) -> Self {
        guard let error else { return .recognized }
        return EmptyCapture.endsQuietly(error) ? .noWords : .failed
    }
}

/// Field identity stays in the keyboard, in memory, for one capture only.
@MainActor
final class KeyboardDictationFeedback {
    private let field: AstraField
    private let reports: LocalDictationReports
    private let ticket: UUID?
    private var stopped: ContinuousClock.Instant?
    private var freeMiB: Int?
    private var valid = true
    let id: String
    var attempted: DictationRecognizer?
    var fallback: LocalDictationReport.Fallback?
    var devTiming: KeyboardDevTiming?

    var canMeasureDev: Bool {
        guard valid, stopped != nil, let ticket else { return false }
        return reports.ticket == ticket
    }

    init?(id: String, field: AstraField?, remote: Bool, reports: LocalDictationReports = .init()) {
        guard let field, field.permitsLocalFeedback, !remote else { return nil }
        self.id = id
        self.field = field
        self.reports = reports
        ticket = reports.ticket
    }

    @discardableResult
    func check(_ current: AstraField?) -> Bool {
        valid = valid && field == current && current?.permitsLocalFeedback == true
        return valid
    }

    @discardableResult
    func stop(in current: AstraField?, available: Int = KeyboardDevBudget.available(),
              at now: ContinuousClock.Instant = .now) -> Bool {
        guard check(current), stopped == nil else { return false }
        stopped = now
        if ticket != nil, available > 0, available != Int.max {
            freeMiB = available / (1 << 20)
        }
        return true
    }

    /// The caller has discarded the recording before it presents the action.
    @discardableResult
    func finish(in current: AstraField?, source: LocalDictationReport.Source,
                outcome: LocalDictationReport.Outcome?, recognizer: DictationRecognizer?,
                retryEnglish: Bool = false, at now: ContinuousClock.Instant = .now) -> Bool {
        guard check(current), let stopped, stopped <= now else { return false }
        valid = false
        if let ticket, let outcome {
            let elapsed = (now - stopped).components
            let milliseconds = elapsed.seconds * 1000 + elapsed.attoseconds / 1_000_000_000_000_000
            reports.record(.init(
                source: source, outcome: outcome, recognizer: recognizer, fallback: fallback,
                milliseconds: Int(milliseconds), freeMiB: freeMiB,
                devTiming: outcome == .recognized ? devTiming : nil
            ), ticket: ticket)
        }
        return retryEnglish
    }
}
