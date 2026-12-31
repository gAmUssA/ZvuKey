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
    var devTiming: KeyboardDevTiming?

    var isValid: Bool {
        guard (0 ... 600_000).contains(milliseconds),
              freeMiB.map({ (0 ... 65536).contains($0) }) ?? true,
              outcome != .recognized || recognizer != nil else { return false }
        guard let devTiming else { return true }
        return source == .keyboard && outcome == .recognized && recognizer == .gigaAMDev
            && fallback == nil && devTiming.fits(within: milliseconds)
    }
}

private struct LocalReportEntry: Codable {
    enum CodingKeys: String, CodingKey {
        case version, consent, recordedAt, report
        case schemaVersion = "schema_version"
    }

    // Keep the original envelope readable by keyboards still on the preceding build.
    static let currentSchema = 2
    let version: Int
    var schemaVersion: Int? = currentSchema
    let consent: UUID
    let recordedAt: Date
    let report: LocalDictationReport

    func valid(at now: Date) -> Bool {
        guard version == 1, report.isValid,
              (0 ..< LocalDictationReports.lifetime).contains(now.timeIntervalSince(recordedAt))
        else { return false }
        switch schemaVersion {
        case nil, 1: return report.devTiming == nil
        case Self.currentSchema: return true
        default: return false
        }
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

    private func entry(now: Date) -> LocalReportEntry? {
        guard let ticket, let defaults, let data = defaults.data(forKey: Key.latest) else { return nil }
        guard let entry = try? JSONDecoder().decode(LocalReportEntry.self, from: data),
              entry.consent == ticket, entry.valid(at: now)
        else {
            defaults.removeObject(forKey: Key.latest)
            return nil
        }
        if entry.schemaVersion != LocalReportEntry.currentSchema {
            // Upgrade the same report only. Preserve its original expiry and recheck consent.
            guard defaults.data(forKey: Key.latest) == data,
                  record(entry.report, ticket: ticket, now: entry.recordedAt)
            else { return nil }
        }
        return entry
    }

    @discardableResult
    func record(_ report: LocalDictationReport, ticket: UUID, now: Date = Date()) -> Bool {
        let entry = LocalReportEntry(version: 1, consent: ticket, recordedAt: now, report: report)
        guard entry.valid(at: now), self.ticket == ticket,
              let data = try? JSONEncoder().encode(entry), let defaults else { return false }
        defaults.set(data, forKey: Key.latest)
        return true
    }
}
