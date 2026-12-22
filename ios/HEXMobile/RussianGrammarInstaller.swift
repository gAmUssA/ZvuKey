import Foundation
import Observation

/// The app is the only writer. Keep staged files alongside the destination so the
/// keyboard sees either the old directory or all six verified files and their receipt.
nonisolated struct RussianGrammarInstaller: Sendable {
    typealias Pack = RussianGrammarPack

    let pack: Pack
    static let source = URL(
        string: "https://github.com/gAmUssA/ZvuKey/releases/download/ru-grammar-v1/ZvuKey-Russian-v1.zip"
    )!
    static let requiredSpace: Int64 = 300_000_000
    private var staging: URL { pack.directory.appendingPathExtension("partial") }

    func download(cellular: Bool, progress: @escaping @Sendable (Double) -> Void) async throws {
        try Task.checkCancellation()
        try removeIfPresent(staging)
        let volume = pack.directory.deletingLastPathComponent()
        if let free = try volume.resourceValues(forKeys: [.volumeAvailableCapacityForImportantUsageKey])
            .volumeAvailableCapacityForImportantUsage, free < Self.requiredSpace {
            throw Pack.Failure.storage
        }
        try await ModelDownload.fetch(
            source: Self.source, size: Pack.archive.bytes, cellular: cellular, progress: progress, install: install
        )
    }

    func install(_ archive: URL) throws {
        guard try Pack.archive.matches(archive) else { throw Pack.Failure.integrity }
        try removeIfPresent(staging)
        let manager = FileManager.default
        var folder = staging
        try manager.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? removeIfPresent(folder) }
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        try folder.setResourceValues(values)
        try CleanupV3Archive.unpack(
            archive: archive, destination: folder, roots: Array(Pack.files.keys),
            limits: .init(entries: Pack.files.count, bytes: 161_000_000)
        )
        let candidate = Pack(directory: folder)
        for name in Pack.files.keys {
            let file = try candidate.verify(name)
            try manager.setAttributes([.protectionKey: FileProtectionType.completeUnlessOpen], ofItemAtPath: file.path)
        }
        try UUID().uuidString.write(to: candidate.receipt, atomically: true, encoding: .utf8)
        guard candidate.installedID != nil else { throw Pack.Failure.integrity }
        try Task.checkCancellation()
        if manager.fileExists(atPath: pack.directory.path) {
            _ = try manager.replaceItemAt(pack.directory, withItemAt: folder, options: .usingNewMetadataOnly)
        } else {
            try manager.moveItem(at: folder, to: pack.directory)
        }
    }

    func remove() throws {
        try removeIfPresent(staging)
        try removeIfPresent(pack.directory)
    }

    private func removeIfPresent(_ url: URL) throws {
        if FileManager.default.fileExists(atPath: url.path) { try FileManager.default.removeItem(at: url) }
    }
}

@Observable
@MainActor
final class RussianGrammarDownload {
    static let shared = RussianGrammarDownload(pack: .shared)
    private let pack: RussianGrammarPack?
    @ObservationIgnored private var task: Task<Void, Never>?
    private(set) var progress: Double?
    private(set) var message: String?
    private(set) var installed = false
    private(set) var hasFiles = false
    var available: Bool { pack != nil }

    init(pack: RussianGrammarPack?) {
        self.pack = pack
        refresh()
    }

    func refresh() {
        guard let pack else { return }
        installed = pack.installedID != nil
        hasFiles = FileManager.default.fileExists(atPath: pack.directory.path)
    }

    func start(cellular: Bool) {
        guard task == nil, let pack else { return }
        progress = 0
        message = nil
        task = Task { [self] in
            defer {
                refresh()
                progress = nil
                task = nil
            }
            do {
                try await RussianGrammarInstaller(pack: pack).download(cellular: cellular) { [weak self] fraction in
                    Task { @MainActor in
                        guard let self, let current = self.progress else { return }
                        self.progress = max(current, fraction)
                    }
                }
            } catch {
                guard !Task.isCancelled else { return }
                switch error {
                case RussianGrammarPack.Failure.storage:
                    message = String(localized: "Free up 300 MB to install Russian grammar.")
                case RussianGrammarPack.Failure.integrity:
                    message = String(localized: "The grammar pack failed verification. Try downloading it again.")
                default:
                    message = String(
                        localized: "Couldn’t install Russian grammar. Check your connection and free space."
                    )
                }
            }
        }
    }

    func cancel() {
        task?.cancel()
    }

    func remove() {
        guard task == nil, let pack else { return }
        message = nil
        do {
            try RussianGrammarInstaller(pack: pack).remove()
        } catch {
            message = String(localized: "Couldn’t remove Russian grammar. Try again.")
        }
        refresh()
    }
}
