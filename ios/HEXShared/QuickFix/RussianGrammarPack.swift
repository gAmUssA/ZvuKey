import Foundation

/// Only the app writes this directory. The keyboard opens one complete version per request.
nonisolated struct RussianGrammarPack: Sendable {
    static let version = "ru-grammar-v1"
    static let archive = ModelFilePin(
        bytes: 102_449_662, sha256: "3bcef150c0339d86e3b184f8bbcdf3d331150c70c2f168e7e4d65028e2dd5076"
    )
    static let files: [String: ModelFilePin] = [
        "model.ort": .init(
            bytes: 136_125_584, sha256: "648dea6cafbd8432460087a8c8872069bd6002a559c242e241fc4e1d0e5bcf29"
        ),
        "pieces.dat": .init(
            bytes: 2_870_998, sha256: "448d7e0e46bce2254a7a55aeda96a385243fb4656c565862783716c5ea55789b"
        ),
        "verbs.dat": .init(
            bytes: 9_548_915, sha256: "b827d846fbe8b38047b41212300caf8df570658e7e39b6be6c6685acfa3adc88"
        ),
        "morphology.dat": .init(
            bytes: 11_508_764, sha256: "ba0d0a1ab7a4772ddf2071f5e2259aad45896f55bbcdb41695fde2ca8b066b13"
        ),
        "edits.json": .init(
            bytes: 25_297, sha256: "e3e3964af0c1656bc3098c67dad2bd4100517a546f5168d48eebfcaf96e88af5"
        ),
        "NOTICE.txt": .init(
            bytes: 14_675, sha256: "d66a21f1f82090349a17008c03d22df4d16dd454242742ceefd96f31a2055a50"
        )
    ]

    enum Failure: Error {
        case integrity, storage, unavailable, memory, inference
    }

    let directory: URL

    static var shared: Self? {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: KeyboardBridge.appGroup)
            .map { Self(directory: $0.appending(path: version, directoryHint: .isDirectory)) }
    }

    var model: URL { directory.appending(path: "model.ort") }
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
}
