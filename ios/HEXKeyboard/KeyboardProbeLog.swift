import Foundation
import os

final class KeyboardProbeLog: @unchecked Sendable {
    static let shared = KeyboardProbeLog()

    #if DEBUG
    private let logger = Logger(subsystem: "anomaly.hex.mobile.keyboard", category: "capture-probe")
    private let lock = NSLock()
    private let url = FileManager.default
        .containerURL(forSecurityApplicationGroupIdentifier: KeyboardBridge.appGroup)?
        .appendingPathComponent(TypingLogStore.diagnosticLogFileName)
    #endif

    /// Past this size the log keeps only its newest `trimmedBytes`, so it never grows
    /// without limit in the App Group.
    static let maximumBytes: UInt64 = 512 * 1024
    static let trimmedBytes = 256 * 1024

    func write(_ message: @autoclosure () -> String) {
        #if DEBUG
        let resolved = message()
        logger.notice("\(resolved, privacy: .public)")
        guard let url else { return }
        let line = "\(ISO8601DateFormatter().string(from: Date())) \(resolved)\n"
        lock.withLock {
            if let handle = try? FileHandle(forWritingTo: url) {
                let size = handle.seekToEndOfFile()
                handle.write(Data(line.utf8))
                try? handle.close()
                if size + UInt64(line.utf8.count) > Self.maximumBytes {
                    Self.trim(url)
                }
            } else {
                try? Data(line.utf8).write(to: url)
            }
        }
        #endif
    }

    /// Keeps the newest `trimmedBytes`, from the first whole line in them.
    static func trim(_ url: URL) {
        guard let data = try? Data(contentsOf: url), data.count > trimmedBytes else { return }
        var tail = data.suffix(trimmedBytes)
        if let newline = tail.firstIndex(of: UInt8(ascii: "\n")) {
            tail = tail[tail.index(after: newline)...]
        }
        try? Data(tail).write(to: url, options: .atomic)
    }

    static func memory() -> String {
        #if DEBUG
        let info = processMemory()
        let footprint = info.map { Double($0.phys_footprint) / 1_048_576 } ?? -1
        let peak = info.map { Double($0.ledger_phys_footprint_peak) / 1_048_576 } ?? -1
        let available = Double(os_proc_available_memory()) / 1_048_576
        return String(format: "[footprint %.1f MB, peak %.1f MB, headroom %.1f MB]", footprint, peak, available)
        #else
        return ""
        #endif
    }
}
