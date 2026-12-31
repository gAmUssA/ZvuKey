import Foundation

/// Core ML generates different programs across OS builds. Keep a local integrity
/// record for this installation in addition to the fixed pins for its source and weights.
nonisolated struct RumbleCompilation: Codable, Equatable {
    private let version: Int
    private let digests: [String: String]

    private enum CodingKeys: String, CodingKey {
        case version = "schema_version"
        case digests
    }

    private static func record(_ pack: RumblePack) -> URL {
        pack.directory.appending(path: "compiler.json")
    }

    static func write(for pack: RumblePack) throws {
        let data = try JSONEncoder().encode(try capture(pack))
        guard data.count <= 16_384 else { throw RumbleError.integrity }
        try data.write(to: record(pack), options: [.withoutOverwriting, .completeFileProtectionUnlessOpen])
    }

    static func isPresent(in pack: RumblePack) -> Bool {
        regular(record(pack), upTo: 16_384)
            && regular(pack.encoder.appending(path: "coremldata.bin"), upTo: 8 << 20)
            && regular(pack.encoder.appending(path: "model.mil"), upTo: 8 << 20)
    }

    private static func regular(_ file: URL, upTo limit: Int) -> Bool {
        guard
            let info = try? file.resourceValues(
                forKeys: [.isRegularFileKey, .isSymbolicLinkKey, .fileSizeKey]
            ), info.isRegularFile == true, info.isSymbolicLink == false, let size = info.fileSize
        else { return false }
        return (1...limit).contains(size)
    }

    static func verify(_ pack: RumblePack) throws {
        guard isPresent(in: pack) else { throw RumbleError.integrity }
        let data = try Data(contentsOf: record(pack))
        let saved: Self
        do {
            saved = try JSONDecoder().decode(Self.self, from: data)
        } catch is DecodingError {
            throw RumbleError.integrity
        }
        guard saved.version == 1, saved == (try capture(pack)) else { throw RumbleError.integrity }
    }

    private static func capture(_ pack: RumblePack) throws -> Self {
        let keys: Set<URLResourceKey> = [.isSymbolicLinkKey, .isDirectoryKey, .isRegularFileKey, .fileSizeKey]
        var digests = [String: String]()
        var remaining = 32
        func collect(_ directory: URL, prefix: String) throws {
            let children = try FileManager.default.contentsOfDirectory(
                at: directory, includingPropertiesForKeys: Array(keys)
            )
            remaining -= children.count
            guard remaining >= 0 else { throw RumbleError.integrity }
            for file in children {
                try Task.checkCancellation()
                let info = try file.resourceValues(forKeys: keys)
                guard info.isSymbolicLink == false else { throw RumbleError.integrity }
                let name = prefix + file.lastPathComponent
                if info.isDirectory == true {
                    try collect(file, prefix: name + "/")
                } else if name != "weights/weight.bin" {
                    guard info.isRegularFile == true, let size = info.fileSize, size <= 8 << 20 else {
                        throw RumbleError.integrity
                    }
                    digests[name] = try ModelFilePin.digest(of: file, beforeEachBlock: Task.checkCancellation)
                }
            }
        }
        try collect(pack.encoder, prefix: "")
        guard digests["coremldata.bin"] != nil, digests["model.mil"] != nil else { throw RumbleError.integrity }
        return Self(version: 1, digests: digests)
    }
}
