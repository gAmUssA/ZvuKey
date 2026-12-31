import CoreML
import Foundation

nonisolated struct RumbleInstaller: Sendable {
    static let revision = "b3fd86b7336a3b28d472bf64b454738bf3425924"
    static let source = URL(
        string: "https://huggingface.co/kaptionai/rumble-2-flash-ane/resolve/"
            + revision + "/kaption-ane-asr-enc8-adq5-ctx1024.zip"
    )!
    static let archive = ModelFilePin(
        bytes: 439_910_946, sha256: "3968dfdd27da42ca36b92a18f88b007d55c590d3b6edaec72ffefe8b539ed3a2"
    )
    static let originalDecoder = ModelFilePin(
        bytes: 283_424_640, sha256: "c49430ce4eb24ca6e6ff154f135c63a0dd98fc2247746824f40d96df7d2bd7ee"
    )
    private static let roots = [
        "encoder.mlpackage", "decoder.gguf", "vocab.bin", "mel.bin", "asr.json", "kaption-ane-package.json"
    ]

    let pack: RumblePack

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
        try await install { destination in
            try await ModelDownload.fetch(
                source: Self.source, size: Self.archive.bytes, cellular: cellular, progress: progress
            ) { url in
                try FileManager.default.moveItem(at: url, to: destination)
            }
        }
    }

    @concurrent
    func install(fetch: @Sendable (URL) async throws -> Void) async throws {
        try Task.checkCancellation()
        let files = FileManager.default
        guard !pack.exists else { throw CocoaError(.fileWriteFileExists) }
        try removeIfPresent(staging)
        var root = staging
        try files.createDirectory(at: root, withIntermediateDirectories: true)
        let prepared = RumblePack(root: root)
        do {
            var flags = URLResourceValues()
            flags.isExcludedFromBackup = true
            try root.setResourceValues(flags)
            let values = try root.resourceValues(forKeys: [.volumeAvailableCapacityForImportantUsageKey])
            if let space = values.volumeAvailableCapacityForImportantUsage, space < 1_500_000_000 {
                throw CocoaError(.fileWriteOutOfSpace)
            }
            let zip = root.appending(path: "model.zip")
            try await fetch(zip)
            guard try Self.archive.matches(zip) else { throw RumbleError.integrity }
            try CleanupV3Archive.unpack(
                archive: zip, destination: root, roots: Self.roots,
                limits: .init(entries: 8, bytes: 471_886_117)
            )
            try files.removeItem(at: zip)
            var destination = prepared.directory
            try files.createDirectory(at: destination, withIntermediateDirectories: false)
            try destination.setResourceValues(flags)
            for name in ["vocab.bin", "mel.bin"] {
                try files.moveItem(at: root.appending(path: name), to: prepared.directory.appending(path: name))
            }
            try Self.packDecoder(root.appending(path: "decoder.gguf"), to: prepared.decoder)
            try Task.checkCancellation()
            let compiled = try await MLModel.compileModel(at: root.appending(path: "encoder.mlpackage"))
            do {
                try files.moveItem(at: compiled, to: prepared.encoder)
            } catch {
                try removeIfPresent(compiled)
                throw error
            }
            try RumbleCompilation.write(for: prepared)
            try prepared.verify()
            try Task.checkCancellation()
            try files.moveItem(at: prepared.directory, to: pack.directory)
        } catch {
            try removeIfPresent(staging)
            throw error
        }
        try removeIfPresent(staging)
    }

    /// The pinned GGUF orders each feed-forward block as gate, norm, up.
    /// Transcribe's CPU graph needs gate and up adjacent in a read-only mapping.
    static func packDecoder(_ source: URL, to destination: URL) throws {
        guard try originalDecoder.matches(source) else { throw RumbleError.integrity }
        let input = try FileHandle(forReadingFrom: source)
        defer { try? input.close() }
        try Data().write(to: destination, options: [.withoutOverwriting, .completeFileProtectionUnlessOpen])
        let output = try FileHandle(forWritingTo: destination)
        defer { try? output.close() }

        func copy(_ length: Int) throws {
            var left = length
            while left > 0 {
                try Task.checkCancellation()
                let size = min(1 << 20, left)
                try autoreleasepool {
                    guard let data = try input.read(upToCount: size), data.count == size else {
                        throw RumbleError.integrity
                    }
                    try output.write(contentsOf: data)
                }
                left -= size
            }
        }

        try input.seek(toOffset: 3_861_504)
        try copy(108_401_536)
        for layer in 0..<14 {
            let outer = layer == 0 || layer == 13
            let projection = outer ? 2_580_480 : 2_162_688
            let layerSize = outer ? 13_419_520 : 12_026_880
            try copy(layerSize - 2 * projection - 4096)
            let gate = try input.offset()
            try input.seek(toOffset: gate + UInt64(projection))
            try copy(4096)
            try input.seek(toOffset: gate)
            try copy(projection)
            try input.seek(toOffset: gate + UInt64(projection + 4096))
            try copy(projection)
        }
        guard try input.offset() == UInt64(originalDecoder.bytes),
            try output.offset() == UInt64(RumblePack.decoderPin.bytes)
        else { throw RumbleError.integrity }
    }
}
