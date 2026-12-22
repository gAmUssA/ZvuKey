import Foundation

nonisolated enum RussianPackKind: String {
    case grammar, punctuation
}

nonisolated protocol RussianPackInstaller: Sendable {
    associatedtype Pack: RussianModelPack
    static var kind: RussianPackKind { get }
    static var requiredSpace: Int64 { get }
    var pack: Pack { get }

    init(pack: Pack)
    func download(cellular: Bool, progress: @escaping @Sendable (Double) -> Void) async throws
}

/// The app is the only writer. Keep staging on the destination volume so the keyboard
/// sees either the old generation or a complete, verified replacement.
nonisolated extension RussianPackInstaller {
    var staging: URL { pack.directory.appendingPathExtension("partial") }

    func checkSpace() throws {
        try Task.checkCancellation()
        try removeIfPresent(staging)
        let volume = pack.directory.deletingLastPathComponent()
        if let free = try volume.resourceValues(forKeys: [.volumeAvailableCapacityForImportantUsageKey])
            .volumeAvailableCapacityForImportantUsage, free < Self.requiredSpace {
            throw Pack.Failure.storage
        }
    }

    func prepare() throws {
        try Task.checkCancellation()
        try removeIfPresent(staging)
        let manager = FileManager.default
        var folder = staging
        try manager.createDirectory(at: folder, withIntermediateDirectories: true)
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        try folder.setResourceValues(values)
    }

    func commit() throws {
        let manager = FileManager.default
        let folder = staging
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

    func discardStaging() {
        try? removeIfPresent(staging)
    }

    private func removeIfPresent(_ url: URL) throws {
        if FileManager.default.fileExists(atPath: url.path) { try FileManager.default.removeItem(at: url) }
    }
}
