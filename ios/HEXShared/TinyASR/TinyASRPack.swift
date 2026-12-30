import CTinyASR
import Foundation

nonisolated enum TinyASRError: HexDescribedError, NoSpeechError, Equatable {
    case integrity, memory, load, decode, noSpeech, busy, duration

    var meansNoSpeech: Bool { self == .noSpeech }

    var errorDescription: String? {
        switch self {
        case .integrity, .load:
            String(localized: "Check TinyASR Lite in ZvuKey → Dictation. You may need to download it again.")
        case .memory: String(localized: "Not enough memory for TinyASR Lite.")
        case .busy: String(localized: "Wait for the previous dictation to finish.")
        case .duration: String(localized: "TinyASR Lite supports recordings up to 90 seconds.")
        case .decode: String(localized: "TinyASR Lite couldn’t finish. Try a shorter phrase.")
        case .noSpeech: String(localized: "No speech heard.")
        }
    }
}

nonisolated enum TinyASRLanguage: String, CaseIterable, Sendable {
    case russian = "ru"
    case english = "en"
    case ukrainian = "uk"

    var locale: String {
        switch self {
        case .russian: "ru-RU"
        case .english: "en-US"
        case .ukrainian: "uk-UA"
        }
    }

    var name: String {
        switch self {
        case .russian: "Русский"
        case .english: "English"
        case .ukrainian: "Українська"
        }
    }
}

nonisolated struct TinyASRSettings {
    static let key = "keyboard.tinyASR.v1"
    let defaults: UserDefaults?

    init(defaults: UserDefaults? = KeyboardBridge.sharedDefaults) {
        self.defaults = defaults
    }

    var language: TinyASRLanguage? {
        get { defaults?.string(forKey: Self.key).flatMap(TinyASRLanguage.init(rawValue:)) }
        nonmutating set {
            if let newValue {
                defaults?.set(newValue.rawValue, forKey: Self.key)
            } else {
                defaults?.removeObject(forKey: Self.key)
            }
        }
    }

    @MainActor
    var allowsSelection: Bool {
        defaults != nil && !LanguageSettings(defaults: defaults).englishOnly
            && !AstraDictation(defaults: defaults).isEnabled
    }

    @MainActor
    var preferred: TinyASRLanguage? {
        guard #available(iOS 26.0, *), let language, allowsSelection else { return nil }
        return language
    }
}

nonisolated struct TinyASRPack: Sendable {
    static var shared: Self? {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: KeyboardBridge.appGroup)
            .map { group in
                let folder = group.appending(
                    path: "Library/Application Support/SpeechModels", directoryHint: .isDirectory
                )
                return Self(root: folder)
            }
    }

    let directory: URL

    init(root: URL) {
        directory = root.appending(path: "tinyasr-lite-v1", directoryHint: .isDirectory)
    }

    init(directory: URL) { self.directory = directory }

    enum File: String, CaseIterable, Sendable {
        case recognizer = "en-ru-uk.tzf"
        case voiceDetector = "silero_vad.onnx"

        var pin: ModelFilePin {
            switch self {
            case .recognizer:
                ModelFilePin(bytes: 38_257_705,
                             sha256: "78ab8bfdf294829dcc804ec9403283bb9ce4e69483ea59812c49ea5934b7ee69")
            case .voiceDetector:
                ModelFilePin(bytes: 2_204_103,
                             sha256: "f6f4407b41e05e277e7f5cfd9b9ae957b1dfe763c6076a934734c0b448e09b31")
            }
        }
    }

    func file(_ item: File) -> URL { directory.appending(path: item.rawValue) }
    var panels: URL { file(.recognizer).deletingPathExtension().appendingPathExtension("zkpanels") }

    /// The same model has different packed bytes on dot-product and paired-vector CPUs.
    static func panelPin(layout: UInt32 = zk_tiny_layout()) -> ModelFilePin? {
        switch layout {
        case 1:
            ModelFilePin(bytes: 36_699_152, sha256: "6a0fc9ad90c059f41a014c14ed46ff7af5b902fe6e7e8e0b8cad65401823bd77")
        case 2:
            ModelFilePin(bytes: 36_699_152, sha256: "75edcce795449eb6b78015f127c8868442d83cd78fa4a32fedf8e5a133df91fb")
        case 3:
            ModelFilePin(bytes: 33_539_920, sha256: "1f439dd1dc0db530fa4184fa6baf469f8990c6e99163a288e7c5581fa5d63d4e")
        default: nil
        }
    }

    var exists: Bool { FileManager.default.fileExists(atPath: directory.path) }

    /// Only the size probe is suitable for a route preview. Workers authenticate before use.
    var hasFiles: Bool {
        guard let info = try? directory.resourceValues(forKeys: [.isDirectoryKey, .isSymbolicLinkKey]),
              info.isDirectory == true, info.isSymbolicLink == false,
              Self.panelPin()?.hasExpectedSize(panels) == true else { return false }
        return File.allCases.allSatisfy { $0.pin.hasExpectedSize(file($0)) }
    }

    func verify() throws {
        guard hasFiles, try Self.panelPin()?.matches(panels) == true else { throw TinyASRError.integrity }
        for item in File.allCases {
            guard try item.pin.matches(file(item)) else { throw TinyASRError.integrity }
        }
    }
}

/// A recording owns its model. All native calls and teardown stay on its worker.
final nonisolated class TinyASRModel {
    let handle: OpaquePointer

    init(pack: TinyASRPack) throws {
        try pack.verify()
        try Task.checkCancellation()
        let model = pack.file(.recognizer).path
        let detector = pack.file(.voiceDetector).path
        guard tinyasr_version() == 10, let loaded = zk_tiny_load(model, detector) else { throw TinyASRError.load }
        handle = loaded
        let languages = (0 ..< tinyasr_lang_count(loaded)).compactMap { index in
            tinyasr_lang(loaded, index).flatMap { String(validatingCString: $0) }
        }
        guard tinyasr_chunk_ms(loaded) == 320,
              Set(languages) == Set(TinyASRLanguage.allCases.map(\.rawValue)) else { throw TinyASRError.load }
    }

    deinit { tinyasr_free(handle) }
}
