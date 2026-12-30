import CTinyASR
import Foundation
import zlib

extension TinyASRPack.File {
    nonisolated var download: URL {
        let revision = "0b8ad96c026b90e3d47e20fa2b3d7b0c87a68239"
        let root = "https://huggingface.co/TelegramMessenger/TinyASR/resolve"
        return URL(string: "\(root)/\(revision)/models/\(rawValue).gz")!
    }

    nonisolated var compressed: ModelFilePin {
        switch self {
        case .recognizer:
            ModelFilePin(bytes: 33_400_935, sha256: "5215d4e6c90b9c119f1267862d83833ba5b6ea9c28c5df4ebefe4265e26f2f53")
        case .voiceDetector:
            ModelFilePin(bytes: 1_936_861, sha256: "4f4fd094f7d05a852d037c5c190c91fd2c0b87047f4f788da63ad7322e7fbc13")
        }
    }
}

/// The app stages a whole generation. The keyboard never opens partial files.
nonisolated struct TinyASRInstaller: Sendable {
    typealias Item = TinyASRPack.File
    static let downloadBytes = Item.allCases.reduce(Int64(0)) { $0 + $1.compressed.bytes }
    let pack: TinyASRPack

    var staging: URL { pack.directory.appendingPathExtension("partial") }
    var hasFiles: Bool { pack.exists || FileManager.default.fileExists(atPath: staging.path) }

    func remove() throws {
        try removeIfPresent(pack.directory)
        try removeIfPresent(staging)
    }

    private func removeIfPresent(_ url: URL) throws {
        do {
            try FileManager.default.removeItem(at: url)
        } catch CocoaError.fileNoSuchFile {
            return
        }
    }

    @concurrent
    func verify() async throws {
        try pack.verify()
    }

    @concurrent
    func download(cellular: Bool, progress: @escaping @Sendable (Double) -> Void) async throws {
        try await install { item, destination, previous in
            let bytes = Double(item.compressed.bytes)
            try await ModelDownload.fetch(source: item.download, size: item.compressed.bytes, cellular: cellular) {
                progress((Double(previous) + $0 * bytes) / Double(Self.downloadBytes))
            } install: { file in
                try FileManager.default.moveItem(at: file, to: destination)
            }
        }
    }

    func install(fetch: @Sendable (Item, URL, Int64) async throws -> Void) async throws {
        try Task.checkCancellation()
        let manager = FileManager.default
        guard !pack.exists else { throw CocoaError(.fileWriteFileExists) }
        try removeIfPresent(staging)
        var folder = staging
        try manager.createDirectory(at: folder, withIntermediateDirectories: true)
        let staged = TinyASRPack(directory: folder)
        do {
            var flags = URLResourceValues()
            flags.isExcludedFromBackup = true
            try folder.setResourceValues(flags)
            var previous: Int64 = 0
            for item in Item.allCases {
                let archive = staged.file(item).appendingPathExtension("gz")
                try Task.checkCancellation()
                try await fetch(item, archive, previous)
                guard try item.compressed.matches(archive) else { throw TinyASRError.integrity }
                try Self.inflate(archive, to: staged.file(item), pin: item.pin)
                try manager.removeItem(at: archive)
                previous += item.compressed.bytes
            }
            try Task.checkCancellation()
            guard zk_tiny_prepare(staged.file(.recognizer).path) == 1 else { throw TinyASRError.load }
            _ = try TinyASRModel(pack: staged)
            try Task.checkCancellation()
            try manager.moveItem(at: folder, to: pack.directory)
        } catch {
            try removeIfPresent(folder)
            throw error
        }
    }

    static func inflate(_ archive: URL, to file: URL, pin: ModelFilePin) throws {
        try Data().write(to: file, options: .withoutOverwriting)
        let output = try FileHandle(forWritingTo: file)
        guard let input = gzopen(archive.path, "rb") else { throw TinyASRError.integrity }
        var buffer = [UInt8](repeating: 0, count: 64 * 1024)
        var remaining = pin.bytes
        do {
            while true {
                try Task.checkCancellation()
                let count = buffer.withUnsafeMutableBytes { gzread(input, $0.baseAddress, UInt32($0.count)) }
                guard count >= 0, Int64(count) <= remaining else { throw TinyASRError.integrity }
                if count == 0 { break }
                remaining -= Int64(count)
                try output.write(contentsOf: buffer.prefix(Int(count)))
            }
            try output.close()
        } catch {
            gzclose(input)
            throw error
        }
        guard gzclose(input) == Z_OK, remaining == 0, try pin.matches(file) else { throw TinyASRError.integrity }
    }
}
