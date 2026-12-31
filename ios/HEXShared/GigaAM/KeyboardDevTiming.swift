import Foundation

/// The opt-in report carries only a cache decision and durations, never file or publication identifiers.
nonisolated struct KeyboardDevTiming: Codable, Equatable, Sendable {
    let reusedVerification: Bool
    let verificationMS: Int
    let loadingMS: Int
    let recognitionMS: Int

    func fits(within total: Int) -> Bool {
        guard (0 ... 600_000).contains(total),
              (0 ... total).contains(verificationMS),
              (0 ... total).contains(loadingMS),
              (0 ... total).contains(recognitionMS) else { return false }
        return verificationMS + loadingMS + recognitionMS <= total
    }
}
