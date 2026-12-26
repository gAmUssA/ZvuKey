import Foundation
import XCTest

extension XCTestCase {
    /// Polls every 10 ms, for up to 4 s, until `condition` holds.
    @MainActor
    @nonobjc func waitForController(_ condition: () -> Bool) async throws {
        for _ in 0 ..< 400 {
            if condition() { return }
            try await Task.sleep(for: .milliseconds(10))
        }
        XCTFail("the controller did not reach the expected state")
    }
}

/// The value at rank `p` (0 to 1) of an ascending list, by nearest rank.
nonisolated func sortedPercentile(_ sorted: [Double], _ p: Double) -> Double {
    guard !sorted.isEmpty else { return 0 }
    let idx = min(sorted.count - 1, max(0, Int((Double(sorted.count - 1) * p).rounded())))
    return sorted[idx]
}

/// Collects failures from concurrent work, to report on the test's own thread.
nonisolated final class FailureCollector: @unchecked Sendable {
    private let lock = NSLock()
    private var messages: [String] = []

    func record(_ message: String) {
        lock.lock()
        messages.append(message)
        lock.unlock()
    }

    func snapshot() -> [String] {
        lock.lock()
        defer { lock.unlock() }
        return messages
    }
}

/// The seeded generator the sampling tests and benchmarks draw from, so every run repeats.
nonisolated struct SplitMix64 {
    private var state: UInt64

    init(seed: UInt64) { state = seed }

    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }

    mutating func unit() -> Double {
        Double(next() >> 11) * 0x1.0p-53
    }

    mutating func gaussian() -> Double {
        let u1 = max(1e-12, unit())
        let u2 = unit()
        return (-2.0 * log(u1)).squareRoot() * cos(2.0 * .pi * u2)
    }
}

/// Typed text as the benchmarks score it: straight apostrophes, trimmed, lowercase.
nonisolated func benchmarkText(_ text: String) -> String {
    text
        .replacingOccurrences(of: "\u{2019}", with: "'")
        .trimmingCharacters(in: .whitespacesAndNewlines)
        .lowercased()
}
