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
