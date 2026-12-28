import Foundation

/// The complete set of fields allowed in a local diagnostic. No free-form strings.
nonisolated struct LocalDictationReport: Codable, Equatable, Sendable {
    enum Source: String, Codable { case keyboard, warm }
    enum Outcome: String, Codable { case recognized, noWords, failed }
    enum Fallback: String, CaseIterable, Codable {
        case memory, duration, loading, busy, unavailable, empty, failed
    }

    let source: Source
    let outcome: Outcome
    let recognizer: DictationRecognizer?
    let fallback: Fallback?
    let milliseconds: Int
    let freeMiB: Int?

    var isValid: Bool {
        (0...600_000).contains(milliseconds) && (freeMiB.map { (0...65_536).contains($0) } ?? true)
            && (outcome != .recognized || recognizer != nil)
    }
}

/// Only the app can change consent. Clearing rotates it too, so an old job
/// finishing later cannot bring the previous report back.
@MainActor
struct LocalDictationReports {
    private enum Key {
        static let consent = "settings.keyboard.localReportConsent"
        static let latest = "keyboard.localReport.v1"
    }

    private struct Entry: Codable {
        let version: Int
        let consent: UUID
        let recordedAt: Date
        let report: LocalDictationReport

        func valid(at now: Date) -> Bool {
            version == 1 && (0..<LocalDictationReports.lifetime).contains(now.timeIntervalSince(recordedAt))
                && report.isValid
        }
    }

    nonisolated static let lifetime: TimeInterval = 24 * 60 * 60
    private let defaults: UserDefaults?

    init(defaults: UserDefaults? = KeyboardBridge.sharedDefaults) {
        self.defaults = defaults
    }

    private var consent: UUID? { defaults?.string(forKey: Key.consent).flatMap(UUID.init(uuidString:)) }

    var enabled: Bool {
        get { consent != nil }
        nonmutating set {
            guard newValue != enabled else { return }
            defaults?.set(newValue ? UUID().uuidString : nil, forKey: Key.consent)
            defaults?.removeObject(forKey: Key.latest)
        }
    }

    var incognito: Bool { KeyboardIncognito.isOn(in: defaults) }
    var ticket: UUID? { incognito ? nil : consent }

    func clear() {
        if enabled { defaults?.set(UUID().uuidString, forKey: Key.consent) }
        defaults?.removeObject(forKey: Key.latest)
    }

    var expiresAt: Date? {
        entry(now: Date())?.recordedAt.addingTimeInterval(Self.lifetime)
    }

    func latest(now: Date = Date()) -> LocalDictationReport? {
        entry(now: now)?.report
    }

    /// Read the finish time and measurements from the same validated entry.
    func latest(after start: Date, ticket: UUID, now: Date) -> LocalDictationReport? {
        guard let entry = entry(now: now), entry.consent == ticket, entry.recordedAt > start else { return nil }
        return entry.report
    }

    private func entry(now: Date) -> Entry? {
        guard let ticket, let data = defaults?.data(forKey: Key.latest) else { return nil }
        guard let entry = try? JSONDecoder().decode(Entry.self, from: data),
              entry.consent == ticket, entry.valid(at: now) else {
            defaults?.removeObject(forKey: Key.latest)
            return nil
        }
        return entry
    }

    @discardableResult
    func record(_ report: LocalDictationReport, ticket: UUID, now: Date = Date()) -> Bool {
        let entry = Entry(version: 1, consent: ticket, recordedAt: now, report: report)
        guard entry.valid(at: now), self.ticket == ticket,
              let data = try? JSONEncoder().encode(entry), let defaults else { return false }
        defaults.set(data, forKey: Key.latest)
        return true
    }
}
