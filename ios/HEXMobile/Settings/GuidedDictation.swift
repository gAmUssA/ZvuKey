import Foundation

/// A foreground view owns this comparison. Only the keyboard's latest report lives on disk.
@MainActor
struct GuidedDictation {
    enum Sample: String {
        case english = "Meet me at the station at six."
        case russian = "Встретимся у станции в шесть."
        case ukrainian = "Зустрінемося біля станції о шостій."

        init(locale: Locale) {
            switch locale.language.languageCode?.identifier {
            case "uk": self = .ukrainian
            case "ru": self = .russian
            default: self = .english
            }
        }
    }

    enum Step: Equatable {
        case noGroup, needsConsent, incognito, relay, ready, expired, waiting
        case review(LocalDictationReport)
        case finished(Comparison)
    }

    struct Comparison: Equatable {
        let first: LocalDictationReport
        let second: LocalDictationReport

        var difference: Int? {
            guard first.outcome == .recognized, second.outcome == .recognized,
                  first.source == second.source, first.recognizer == second.recognizer,
                  first.fallback == second.fallback else { return nil }
            return second.milliseconds - first.milliseconds
        }
    }

    private struct Session {
        let consent: UUID
        let deadline: Date
        var since: Date
        var first: LocalDictationReport?
    }

    static let lifetime: TimeInterval = 600

    private let reports: LocalDictationReports
    private let relay: AstraDictation
    private let shared: Bool
    private var session: Session?
    private(set) var step = Step.ready
    var deadline: Date? { session?.deadline }
    var isSecond: Bool { session?.first != nil }

    init(reports: LocalDictationReports, relay: AstraDictation, shared: Bool) {
        self.reports = reports
        self.relay = relay
        self.shared = shared
        refresh()
    }

    mutating func start(now: Date = Date()) {
        refresh(now: now)
        guard step == .ready || step == .expired, let ticket = reports.ticket else { return }
        session = Session(consent: ticket, deadline: now.addingTimeInterval(Self.lifetime), since: now)
        step = .waiting
    }

    mutating func refresh(now: Date = Date()) {
        guard shared else { return reset(.noGroup) }
        guard !reports.incognito else { return reset(.incognito) }
        guard !relay.isEnabled else { return reset(.relay) }
        guard let ticket = reports.ticket else { return reset(.needsConsent) }
        guard let session, session.consent == ticket else {
            return reset(step == .expired ? .expired : .ready)
        }
        guard now >= session.since, now < session.deadline else { return reset(.expired) }
        // Once shown, an attempt cannot silently change before the user confirms it.
        if step == .waiting, let result = reports.latest(after: session.since, ticket: ticket, now: now) {
            step = .review(result)
        }
    }

    mutating func confirm(now: Date = Date()) {
        guard case .review = step else { return }
        refresh(now: now)
        guard case let .review(result) = step, result.outcome == .recognized else { return }
        if let first = session?.first {
            step = .finished(Comparison(first: first, second: result))
        } else {
            session?.first = result
            session?.since = now
            step = .waiting
        }
    }

    mutating func retry(now: Date = Date()) {
        guard case .review = step else { return }
        refresh(now: now)
        guard case .review = step else { return }
        session?.since = now
        step = .waiting
    }

    mutating func cancel() {
        reset(.ready)
        refresh()
    }

    private mutating func reset(_ next: Step) {
        session = nil
        step = next
    }
}
