import Foundation

nonisolated enum RussianPackError: Error {
    case integrity, storage, unavailable, memory, inference
}

/// The app is the only writer. The keyboard opens a verified generation per request.
nonisolated protocol RussianModelPack: Sendable {
    static var version: String { get }
    static var files: [String: ModelFilePin] { get }
    var directory: URL { get }

    init(directory: URL)
}

nonisolated extension RussianModelPack {
    typealias Failure = RussianPackError

    static var shared: Self? {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: KeyboardBridge.appGroup)
            .map { Self(directory: $0.appending(path: version, directoryHint: .isDirectory)) }
    }

    var receipt: URL { directory.appending(path: "installed") }

    var installedID: UUID? {
        guard let root = try? directory.resourceValues(forKeys: [.isDirectoryKey, .isSymbolicLinkKey]),
              root.isDirectory == true, root.isSymbolicLink == false,
              let info = try? receipt.resourceValues(forKeys: [.fileSizeKey, .isRegularFileKey, .isSymbolicLinkKey]),
              info.fileSize == 36, info.isRegularFile == true, info.isSymbolicLink == false,
              let id = try? String(contentsOf: receipt, encoding: .utf8),
              Self.files.allSatisfy({ $1.hasExpectedSize(directory.appending(path: $0)) })
        else { return nil }
        return UUID(uuidString: id)
    }

    func verify(_ name: String) throws -> URL {
        let file = directory.appending(path: name)
        guard let pin = Self.files[name], try pin.matches(file) else { throw Failure.integrity }
        return file
    }
}

/// Sorted UTF-8 pairs. A compact offset index permits binary search without loading the
/// whole vocabulary into the extension's heap. Validate each accessed range before slicing.
nonisolated struct RussianTable {
    private let data: Data
    private let count: Int
    private let start: Int

    init(file: URL) throws {
        let mapped = try Data(contentsOf: file, options: .alwaysMapped)
        guard mapped.count >= 12 else { throw RussianGrammarPack.Failure.integrity }
        let count = mapped.withUnsafeBytes { Int($0.loadUnaligned(as: UInt32.self)) }
        let start = (count + 2) * 4
        guard count > 0, start < mapped.count else { throw RussianGrammarPack.Failure.integrity }
        self.data = mapped
        self.count = count
        self.start = start
        guard offset(0) == start, offset(count) == data.count else { throw RussianGrammarPack.Failure.integrity }
    }

    private func offset(_ index: Int) -> Int {
        data.withUnsafeBytes {
            start + Int($0.loadUnaligned(fromByteOffset: (index + 1) * 4, as: UInt32.self))
        }
    }

    subscript(key: String) -> String? {
        var low = 0
        var high = count
        while low < high {
            let index = (low + high) / 2
            let begin = offset(index)
            let end = offset(index + 1)
            guard begin < end, end <= data.count, end - begin <= 4096,
                  let split = data[begin..<end].firstIndex(of: 0), split > begin else { return nil }
            let candidate = data[begin..<split]
            if candidate.elementsEqual(key.utf8) {
                return String(bytes: data[(split + 1)..<end], encoding: .utf8)
            }
            if candidate.lexicographicallyPrecedes(key.utf8) {
                low = index + 1
            } else {
                high = index
            }
        }
        return nil
    }

    /// Longest-match WordPiece. Each vocabulary reserves a different unknown token.
    func tokenize(_ word: String, unknown: Int64) -> [Int64] {
        var tokens: [Int64] = []
        var remaining = word[...]
        while !remaining.isEmpty {
            var prefix = remaining
            while !prefix.isEmpty {
                let piece = (tokens.isEmpty ? "" : "##") + prefix
                if let value = self[piece], let token = Int64(value) {
                    tokens.append(token)
                    break
                }
                prefix = prefix.dropLast()
            }
            if prefix.isEmpty { return [unknown] }
            remaining = remaining.dropFirst(prefix.count)
        }
        return tokens
    }
}
