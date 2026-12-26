import CoreML
import Foundation

/// Downloads, verifies, unpacks, and compiles Settings › Labs › 14-language speech model in
/// `HEXMobile` only (`HEXKeyboard` never performs network requests or compiles `.mlpackage`
/// bundles). The pinned zip downloads to a resumable `.partial`, is verified by exact byte size
/// and streaming SHA-256 before unpacking, compiles both `.mlpackage` bundles to `.mlmodelc`,
/// removes raw packages and the `.partial` zip, and writes `.complete` last.
nonisolated enum CohereNanoInstaller {
    enum InstallError: ModelArchiveFailure, Equatable, LocalizedError {
        case badStatus(Int)
        case sizeMismatch(got: Int64, expected: Int64)
        case checksumMismatch
        case invalidBundle
        case compileFailed(String)

        var errorDescription: String? {
            switch self {
            case .badStatus(let status): "speech model download failed with HTTP \(status)"
            case .sizeMismatch(let got, let expected): "downloaded \(got) bytes for the speech model, expected \(expected)"
            case .checksumMismatch: "checksum mismatch for the speech model"
            case .invalidBundle: "the speech model bundle is invalid"
            case .compileFailed(let message): "could not prepare the speech model: \(message)"
            }
        }
    }

    static let archiveLimits = CleanupV3Archive.Limits(entries: 64, bytes: 600 << 20)
    /// Transient peak during unpack + compile is ~1.33 GB; settled on disk is ~440 MB.
    static let freeSpaceNeeded: Int64 = 1_500_000_000

    static func partialURL(for release: CohereNanoModelStore.Release, in root: URL) -> URL {
        root.appendingPathComponent("\(release.asset).partial", isDirectory: false)
    }

    private static func stagingURL(in root: URL) -> URL {
        root.appendingPathComponent(".\(CohereNanoModelStore.folderName).unpacking", isDirectory: true)
    }

    @discardableResult
    static func install(
        release: CohereNanoModelStore.Release = CohereNanoModelStore.release,
        root: URL = CohereNanoModelStore.modelsRoot,
        fetch: (URL) async throws -> Void,
        compile: (URL) async throws -> URL = { try await MLModel.compileModel(at: $0) },
        preparing: () -> Void = {}
    ) async throws -> URL {
        let fm = FileManager.default
        try SpeechModelStore.prepareFolder(root)
        let target = root.appendingPathComponent(CohereNanoModelStore.folderName, isDirectory: true)
        if CohereNanoModelStore.installed(in: target, release: release, requiresMarker: true) != nil {
            return target
        }

        let partial = partialURL(for: release, in: root)
        try await archive(for: release).install(to: partial, fetch: fetch)
        preparing()

        let staging = stagingURL(in: root)
        try? fm.removeItem(at: staging)
        try fm.createDirectory(at: staging, withIntermediateDirectories: true)
        do {
            try CleanupV3Archive.unpack(
                archive: partial,
                destination: staging,
                roots: CohereNanoModelStore.archiveEntries,
                limits: archiveLimits
            )
            let encPkg = staging.appendingPathComponent(CohereNanoModelStore.encoderPackageName, isDirectory: true)
            let decPkg = staging.appendingPathComponent(CohereNanoModelStore.decoderPackageName, isDirectory: true)
            guard CohereNanoModelStore.isDirectory(encPkg, fm), CohereNanoModelStore.isDirectory(decPkg, fm),
                  CohereNanoModelStore.requiredFiles.allSatisfy({
                      fm.fileExists(atPath: staging.appendingPathComponent($0).path)
                  }) else {
                throw InstallError.invalidBundle
            }
            try Task.checkCancellation()

            // Compile each package and delete its raw .mlpackage immediately to limit peak disk use.
            try await compileAndReplace(
                package: encPkg,
                destination: staging.appendingPathComponent(release.compiledEncoderName, isDirectory: true),
                compile: compile,
                fm: fm
            )
            try Task.checkCancellation()
            try await compileAndReplace(
                package: decPkg,
                destination: staging.appendingPathComponent(release.compiledDecoderName, isDirectory: true),
                compile: compile,
                fm: fm
            )
            try Task.checkCancellation()

            if fm.fileExists(atPath: target.path) {
                try? fm.removeItem(at: target.appendingPathComponent(CohereNanoModelStore.completeMarker))
                try fm.removeItem(at: target)
            }
            try fm.moveItem(at: staging, to: target)
            try Data(release.sha256.utf8).write(
                to: target.appendingPathComponent(CohereNanoModelStore.completeMarker),
                options: .atomic
            )
            try? fm.removeItem(at: partial)
            return target
        } catch {
            try? fm.removeItem(at: staging)
            if !(error is CancellationError) {
                try? fm.removeItem(at: partial)
            }
            throw error
        }
    }

    private static func compileAndReplace(
        package: URL,
        destination: URL,
        compile: (URL) async throws -> URL,
        fm: FileManager
    ) async throws {
        let compiled: URL
        do {
            compiled = try await compile(package)
        } catch is CancellationError {
            throw CancellationError()
        } catch {
            throw InstallError.compileFailed(error.localizedDescription)
        }
        do {
            try fm.moveItem(at: compiled, to: destination)
        } catch {
            try? fm.removeItem(at: compiled)
            throw error
        }
        try fm.removeItem(at: package)
    }

    /// Removes any in-progress `.partial` download and hidden staging folder, leaving a completed install intact.
    static func removePartial(
        release: CohereNanoModelStore.Release = CohereNanoModelStore.release,
        root: URL = CohereNanoModelStore.modelsRoot
    ) {
        let fm = FileManager.default
        try? fm.removeItem(at: partialURL(for: release, in: root))
        try? fm.removeItem(at: stagingURL(in: root))
    }

    /// Deletes the installed model and any partial/staging files; removes `.complete` first so the
    /// keyboard never sees a half-deleted folder.
    @discardableResult
    static func remove(
        release: CohereNanoModelStore.Release = CohereNanoModelStore.release,
        root: URL = CohereNanoModelStore.modelsRoot
    ) -> Int64 {
        let fm = FileManager.default
        let target = root.appendingPathComponent(CohereNanoModelStore.folderName, isDirectory: true)
        let partial = partialURL(for: release, in: root)
        let staging = stagingURL(in: root)
        let freed = KeyboardParakeetDownload.bytesOnDisk(target)
            + KeyboardParakeetDownload.bytesOnDisk(staging)
            + (CleanupV3ModelStore.fileSize(of: partial) ?? 0)
        try? fm.removeItem(at: target.appendingPathComponent(CohereNanoModelStore.completeMarker))
        for url in [target, staging, partial] {
            try? fm.removeItem(at: url)
        }
        return freed
    }

    static func archive(for release: CohereNanoModelStore.Release = CohereNanoModelStore.release) -> ModelArchive<InstallError> {
        ModelArchive(source: release.downloadURL, bytes: release.bytes, sha256: release.sha256)
    }
}
