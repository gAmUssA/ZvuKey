import Foundation

nonisolated enum GigaAMError: HexDescribedError, NoSpeechError {
    case download, integrity, insufficientMemory, load, decode, noSpeech, audibleEmpty

    var errorDescription: String? {
        switch self {
        case .download:
            String(localized: "Couldn’t download GigaAM. Check your connection and storage, then try again.")
        case .integrity: String(localized: "GigaAM didn’t pass verification. Remove the file and download it again.")
        case .insufficientMemory:
            String(localized: "Not enough memory for GigaAM. Close other apps or try the smaller model.")
        case .load: String(localized: "Couldn’t load GigaAM on this iPhone.")
        case .decode: String(localized: "GigaAM couldn’t finish that recording. Try a shorter phrase.")
        case .noSpeech, .audibleEmpty: String(localized: "No speech heard.")
        }
    }

    var meansNoSpeech: Bool { self == .noSpeech || self == .audibleEmpty }

    /// The shared copy can fail independently of the app's download.
    var keyboardHint: String? {
        switch self {
        case .insufficientMemory: String(localized: "Not enough memory to dictate here")
        case .integrity, .load: String(localized: "Open ZvuKey to dictate with GigaAM")
        case .download, .decode, .noSpeech, .audibleEmpty: nil
        }
    }
}

nonisolated struct GigaAMArtifact: Sendable {
    let source: URL
    let bytes: Int64
    let sha256: String
    let variant: String

    private var pin: ModelFilePin { ModelFilePin(bytes: bytes, sha256: sha256) }

    func hasExpectedSize(_ file: URL) -> Bool {
        pin.hasExpectedSize(file)
    }

    func verify(_ file: URL) throws {
        guard try pin.matches(file) else { throw GigaAMError.integrity }
    }
}

extension GigaAMModel {
    var artifact: GigaAMArtifact {
        switch self {
        case .multilingual:
            GigaAMArtifact(
                source: URL(
                    string: "https://huggingface.co/handy-computer/gigaam-multilingual-v2-e2e-rnnt-gguf/"
                        + "resolve/900498822f139362454a97a487a9e9778ca57b01/gigaam-multilingual-v2-e2e-rnnt-Q8_0.gguf"
                )!,
                bytes: 827_548_800,
                sha256: "7918692c4479aef98a73df426df7d0487919676880f5ce667d8c484413cfaf03",
                variant: "gigaam-multilingual-v2-e2e-rnnt"
            )
        case .developer:
            GigaAMArtifact(
                source: URL(
                    string: "https://huggingface.co/alesha-pro/GigaAM-Dev-GGUF/"
                        + "resolve/102584fc3d286fb9bbfdffdec223141fe8000a2f/GigaAM-Dev-Q8_0.gguf"
                )!,
                bytes: 255_076_352,
                sha256: "058bf20a7e3ad2184b25178aa4ec00fcaf6f7622d4563641521d0e98f6b7448b",
                variant: "gigaam-v4-e2e-rnnt"
            )
        }
    }
}

/// Downloads live in the app. Only an explicit opt-in publishes Dev to the App Group.
nonisolated struct GigaAMFiles: Sendable {
    let directory: URL

    init(directory: URL = URL.applicationSupportDirectory.appending(path: "GigaAM", directoryHint: .isDirectory)) {
        self.directory = directory
    }

    func file(_ model: GigaAMModel) -> URL {
        directory.appending(path: model.rawValue + ".gguf")
    }

    func contains(_ model: GigaAMModel) -> Bool {
        FileManager.default.fileExists(atPath: file(model).path)
    }

    private func createFolder() throws {
        var folder = directory
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        try folder.setResourceValues(values)
    }

    func install(_ temporary: URL, as model: GigaAMModel) throws {
        try model.artifact.verify(temporary)
        try createFolder()
        try Task.checkCancellation()
        try FileManager.default.moveItem(at: temporary, to: file(model))
    }

    static var keyboard: GigaAMFiles? {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: KeyboardBridge.appGroup)
            .map { GigaAMFiles(directory: $0.appending(path: "KeyboardDev", directoryHint: .isDirectory)) }
    }

    private var stagingFile: URL { file(.developer).appendingPathExtension("partial") }

    private func clearStagingFile() throws {
        if FileManager.default.fileExists(atPath: stagingFile.path) {
            try FileManager.default.removeItem(at: stagingFile)
        }
    }

    /// Copy inside the destination volume, verify, then atomically publish. Never
    /// truncate a file another process may still have mapped.
    func publishDeveloper(from source: GigaAMFiles) throws {
        try Task.checkCancellation()
        try createFolder()
        let manager = FileManager.default
        // The app's installer is the only writer. Reclaim any interrupted
        // copy before allocating another 255 MB, even after a process exit.
        try clearStagingFile()
        let temporary = stagingFile
        defer { try? clearStagingFile() }
        try manager.copyItem(at: source.file(.developer), to: temporary)
        try manager.setAttributes([.protectionKey: FileProtectionType.completeUnlessOpen], ofItemAtPath: temporary.path)
        try GigaAMModel.developer.artifact.verify(temporary)
        try Task.checkCancellation()
        let destination = file(.developer)
        if contains(.developer) {
            _ = try manager.replaceItemAt(destination, withItemAt: temporary)
        } else {
            try manager.moveItem(at: temporary, to: destination)
        }
    }

    func remove(_ model: GigaAMModel) throws {
        if model == .developer { try clearStagingFile() }
        if contains(model) { try FileManager.default.removeItem(at: file(model)) }
    }
}
