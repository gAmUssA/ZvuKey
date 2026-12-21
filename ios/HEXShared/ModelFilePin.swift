import CryptoKit
import Foundation

/// Check the expected size and digest before a downloaded model or dictionary is parsed.
nonisolated struct ModelFilePin: Sendable {
    let bytes: Int64
    let sha256: String

    func hasExpectedSize(_ file: URL) -> Bool {
        guard let info = try? file.resourceValues(forKeys: [.fileSizeKey, .isRegularFileKey, .isSymbolicLinkKey])
        else { return false }
        return info.isRegularFile == true && info.isSymbolicLink != true && info.fileSize == Int(bytes)
    }

    func matches(_ file: URL) throws -> Bool {
        try Task.checkCancellation()
        guard hasExpectedSize(file) else { return false }
        let stream = try FileHandle(forReadingFrom: file)
        defer { try? stream.close() }
        var digest = SHA256()
        // A worker task can otherwise retain a file's worth of autoreleased buffers.
        var reachedEnd = false
        repeat {
            try Task.checkCancellation()
            reachedEnd = try autoreleasepool {
                guard let block = try stream.read(upToCount: 1 << 20), !block.isEmpty else { return true }
                digest.update(data: block)
                return false
            }
        } while !reachedEnd
        let actual = digest.finalize().map { String(format: "%02x", $0) }.joined()
        return actual == sha256
    }
}
