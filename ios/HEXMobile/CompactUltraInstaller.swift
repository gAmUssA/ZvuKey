import CoreML
import Foundation

/// The app alone installs the optional encoder. The keyboard reads only a completed generation.
nonisolated struct CompactUltraInstaller: Sendable {
    enum Failure: Error { case integrity, space, compilation }

    static let source = URL(
        string: "https://github.com/shelajev/ZvuKey/releases/download/compact-ultra-v1/CompactUltra-Encoder.zip"
    )!
    static let archive = ModelFilePin(
        bytes: 605_290_144, sha256: CompactUltraModel.digest
    )
    static let files = [
        "Manifest.json": ModelFilePin(
            bytes: 544, sha256: "c73bb26716cc17125c48665798b6c7604b6556932983fb9185c6b3ed364d30c5"
        ),
        "Data/com.apple.CoreML/model.mlmodel": ModelFilePin(
            bytes: 575_451, sha256: "68d4be2ee1f394a0315adb652d8e6e3c0aaa0a595804ba4cc7c86511bac1bbcc"
        ),
        "Data/com.apple.CoreML/weights/weight.bin": ModelFilePin(
            bytes: 604_712_064, sha256: "a5691cfefda648bf2ee881046d63ed9b1d0fa2d73c60729c83f02fe85bef7c06"
        )
    ]
    static let requiredSpace: Int64 = 2_000_000_000
    let root: URL

    init(root: URL = SpeechModelStore.root) {
        self.root = root
    }

    var staging: URL { root.appendingPathComponent(".compact-ultra-v1.partial", isDirectory: true) }
    var target: URL { CompactUltraModel.directory(in: root) }

    func remove() throws {
        try removeIfPresent(staging)
        try removeIfPresent(target)
    }

    private func removeIfPresent(_ url: URL) throws {
        do {
            try FileManager.default.removeItem(at: url)
        } catch CocoaError.fileNoSuchFile {
            return
        }
    }

    func download(cellular: Bool, progress: @escaping @Sendable (Double) -> Void) async throws {
        try await install { destination in
            try await ModelDownload.fetch(
                source: Self.source, size: Self.archive.bytes, cellular: cellular, progress: progress
            ) { file in
                try FileManager.default.moveItem(at: file, to: destination)
            }
        }
    }

    func install(fetch: @Sendable (URL) async throws -> Void) async throws {
        try Task.checkCancellation()
        let files = FileManager.default
        try removeIfPresent(staging)
        try files.createDirectory(at: root, withIntermediateDirectories: true)
        let capacity = try root.resourceValues(forKeys: [.volumeAvailableCapacityForImportantUsageKey])
        if let space = capacity.volumeAvailableCapacityForImportantUsage, space < Self.requiredSpace {
            throw Failure.space
        }
        var folder = staging
        try files.createDirectory(at: folder, withIntermediateDirectories: false)
        defer { try? removeIfPresent(staging) }
        var flags = URLResourceValues()
        flags.isExcludedFromBackup = true
        try folder.setResourceValues(flags)

        let zip = staging.appendingPathComponent("encoder.zip")
        try await fetch(zip)
        guard try Self.archive.matches(zip) else { throw Failure.integrity }
        let source = staging.appendingPathComponent("CompactUltra-Encoder", isDirectory: true)
        try CleanupV3Archive.unpack(
            archive: zip, destination: staging, roots: [source.lastPathComponent],
            limits: .init(entries: 5, bytes: UInt64(Self.archive.bytes))
        )
        try files.removeItem(at: zip)
        let package = source.appendingPathComponent("Folded.mlpackage", isDirectory: true)
        for (name, pin) in Self.files {
            guard try pin.matches(package.appendingPathComponent(name)) else { throw Failure.integrity }
        }

        try Task.checkCancellation()
        let compiled = try await MLModel.compileModel(at: package)
        defer { try? removeIfPresent(compiled) }
        try Task.checkCancellation()
        try files.removeItem(at: source)
        let encoder = staging.appendingPathComponent(CompactUltraModel.encoderName, isDirectory: true)
        try files.moveItem(at: compiled, to: encoder)
        guard files.fileExists(atPath: encoder.appendingPathComponent("coremldata.bin").path) else {
            throw Failure.compilation
        }
        try Data(Self.archive.sha256.utf8).write(
            to: staging.appendingPathComponent(CompactUltraModel.complete),
            options: [.atomic, .completeFileProtectionUnlessOpen]
        )
        try Task.checkCancellation()
        if files.fileExists(atPath: target.path) {
            _ = try files.replaceItemAt(target, withItemAt: staging, options: .usingNewMetadataOnly)
        } else {
            try files.moveItem(at: staging, to: target)
        }
    }
}
