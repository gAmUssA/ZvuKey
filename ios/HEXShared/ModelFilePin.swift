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
        return try Self.digest(of: file, beforeEachBlock: Task.checkCancellation) == sha256
    }

    static func digest(of file: URL, beforeEachBlock: () throws -> Void = {}) throws -> String {
        let stream = try FileHandle(forReadingFrom: file)
        defer { try? stream.close() }
        var digest = SHA256()
        // A worker task can otherwise retain a file's worth of autoreleased buffers.
        var reachedEnd = false
        repeat {
            try beforeEachBlock()
            reachedEnd = try autoreleasepool {
                guard let block = try stream.read(upToCount: 1 << 20), !block.isEmpty else { return true }
                digest.update(data: block)
                return false
            }
        } while !reachedEnd
        return digest.finalize().map { String(format: "%02x", $0) }.joined()
    }
}
