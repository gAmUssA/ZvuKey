import Foundation

nonisolated enum RumbleError: HexDescribedError, NoSpeechError, Equatable {
    case integrity, memory, load, decode, noSpeech, busy, duration, incomplete

    var meansNoSpeech: Bool { self == .noSpeech }

    var errorDescription: String? {
        switch self {
        case .integrity, .load:
            String(localized: """
            Check Rumble 2 Flash in Dictation → Models and downloads. You may need to download it again.
            """)
        case .memory: String(localized: "Not enough memory for Rumble 2 Flash.")
        case .busy: String(localized: "Wait for the previous dictation to finish.")
        case .duration: String(localized: "Try up to 8 seconds with Rumble.")
        case .incomplete: String(localized: "Incomplete recording. Try again.")
        case .decode: String(localized: "Rumble 2 Flash couldn’t finish. Try a shorter phrase.")
        case .noSpeech: String(localized: "No speech heard.")
        }
    }

    var fallback: LocalDictationReport.Fallback? {
        switch self {
        case .memory: .memory
        case .load: .loading
        case .integrity: .unavailable
        case .busy: .busy
        case .duration: .duration
        case .decode: .failed
        case .noSpeech, .incomplete: nil
        }
    }
}

/// The app publishes an immutable directory. Only a completed installation
/// can appear in the keyboard. Native calls use the pins, never the preview.
nonisolated struct RumblePack: Sendable {
    static var shared: Self? {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: KeyboardBridge.appGroup)
            .map { Self(root: $0.appending(path: "Library/Application Support/SpeechModels")) }
    }

    let directory: URL

    init(root: URL) {
        directory = root.appending(path: "rumble-2-flash-v1", directoryHint: .isDirectory)
    }

    var encoder: URL { directory.appending(path: "encoder.mlmodelc", directoryHint: .isDirectory) }
    var decoder: URL { directory.appending(path: "decoder.zkr") }
    var filters: URL { directory.appending(path: "mel.bin") }
    var vocabulary: URL { directory.appending(path: "vocab.bin") }

    static let decoderPin = ModelFilePin(
        bytes: 279_563_136, sha256: "7fa41561776323ed08d11950664d222e7d081d88c03e2ed9ba9da0b3d393c0be"
    )
    static let weights = ModelFilePin(
        bytes: 187_106_176, sha256: "d31948cbc2b383385bcca71aadf25ed2599b4fd7aadf5693d51a46e00f297f37"
    )
    static let filtersPin = ModelFilePin(
        bytes: 102_928, sha256: "f9c647ec10e1864b15c7c08e1f7501d7e1a1fb036e5ab5e56c6fa10d3fae71b4"
    )
    static let vocabularyPin = ModelFilePin(
        bytes: 935_147, sha256: "3a6134d3e017397a3ca1d2ef61744158ee556152ede345ac5eb7ac98bdab96b3"
    )

    var exists: Bool { FileManager.default.fileExists(atPath: directory.path) }

    private static func isDirectory(_ url: URL) -> Bool {
        guard let values = try? url.resourceValues(forKeys: [.isDirectoryKey, .isSymbolicLinkKey]) else {
            return false
        }
        return values.isDirectory == true && values.isSymbolicLink == false
    }

    private var files: [(URL, ModelFilePin)] {
        [
            (filters, Self.filtersPin), (vocabulary, Self.vocabularyPin), (decoder, Self.decoderPin),
            (encoder.appending(path: "weights/weight.bin"), Self.weights)
        ]
    }

    var hasFiles: Bool {
        Self.isDirectory(directory) && Self.isDirectory(encoder) && Self.isDirectory(encoder.appending(path: "weights"))
            && files.allSatisfy { $0.1.hasExpectedSize($0.0) }
            && RumbleCompilation.isPresent(in: self)
    }

    func verify() throws {
        guard hasFiles else { throw RumbleError.integrity }
        try RumbleCompilation.verify(self)
        for (file, pin) in files {
            guard try pin.matches(file) else { throw RumbleError.integrity }
        }
    }
}

nonisolated enum RumbleBudget {
    static let load = 48 << 20
    static let decode = 32 << 20
    static let reserve = 8 << 20
}

extension RumblePack {
    nonisolated static func hint(for language: KeyboardPackLanguage) -> Int32? {
        switch language {
        case .english: 5688
        case .russian: 7558
        case .ukrainian: nil
        }
    }
}
