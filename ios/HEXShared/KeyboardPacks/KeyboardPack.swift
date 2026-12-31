import Foundation

nonisolated enum KeyboardPackLanguage: String, CaseIterable, Sendable {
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

nonisolated enum KeyboardPack: String, CaseIterable, Sendable {
    case tinyASR, rumble

    var languages: [KeyboardPackLanguage] {
        switch self {
        case .tinyASR: KeyboardPackLanguage.allCases
        case .rumble: [.russian, .english]
        }
    }

    var recognizer: DictationRecognizer {
        switch self {
        case .tinyASR: .tinyASRLite
        case .rumble: .rumble2Flash
        }
    }

    var key: String {
        switch self {
        case .tinyASR: "keyboard.tinyASR.v1"
        case .rumble: "keyboard.rumble.v1"
        }
    }

    var hasFiles: Bool {
        switch self {
        case .tinyASR: TinyASRPack.shared?.hasFiles == true
        case .rumble: RumblePack.shared?.hasFiles == true
        }
    }

    var missingFiles: String {
        switch self {
        case .tinyASR: TinyASRError.integrity.localizedDescription
        case .rumble: RumbleError.integrity.localizedDescription
        }
    }
}

nonisolated struct KeyboardPackChoice: Equatable, Sendable {
    let model: KeyboardPack
    let language: KeyboardPackLanguage

    @MainActor
    static func preferred(defaults: UserDefaults? = KeyboardBridge.sharedDefaults) -> Self? {
        for model in KeyboardPack.allCases {
            let settings = KeyboardPackSettings(model, defaults: defaults)
            if let language = settings.preferred { return Self(model: model, language: language) }
        }
        return nil
    }

    @MainActor
    static func active(defaults: UserDefaults? = KeyboardBridge.sharedDefaults) -> Self? {
        guard let choice = preferred(defaults: defaults), choice.model.hasFiles,
            !KeyboardPackSettings(choice.model, defaults: defaults).loadGuard.lastLoadWasInterrupted
        else { return nil }
        return choice
    }
}

nonisolated struct KeyboardPackSettings {
    let model: KeyboardPack
    let defaults: UserDefaults?

    init(_ model: KeyboardPack, defaults: UserDefaults? = KeyboardBridge.sharedDefaults) {
        self.model = model
        self.defaults = defaults
    }

    var language: KeyboardPackLanguage? {
        get {
            switch model {
            case .tinyASR:
                return defaults?.string(forKey: model.key).flatMap(KeyboardPackLanguage.init(rawValue:))
            case .rumble:
                guard let record = defaults?.dictionary(forKey: model.key) as? [String: String],
                    record["schema_version"] == "1", let raw = record["language"],
                    let language = KeyboardPackLanguage(rawValue: raw), model.languages.contains(language)
                else { return nil }
                return language
            }
        }
        nonmutating set {
            guard let newValue else {
                defaults?.removeObject(forKey: model.key)
                return
            }
            guard model.languages.contains(newValue) else { return }
            for other in KeyboardPack.allCases where other != model {
                defaults?.removeObject(forKey: other.key)
            }
            switch model {
            case .tinyASR:
                defaults?.set(newValue.rawValue, forKey: model.key)
            case .rumble:
                defaults?.set(["schema_version": "1", "language": newValue.rawValue], forKey: model.key)
            }
        }
    }

    var loadGuard: ParakeetLoadGuard {
        let id = model == .tinyASR ? "keyboardTinyASR.v1" : "keyboardRumble.v1"
        return ParakeetLoadGuard(model: id, defaults: defaults ?? .standard)
    }

    @MainActor
    var allowsSelection: Bool {
        defaults != nil && !LanguageSettings(defaults: defaults).englishOnly
            && !AstraDictation(defaults: defaults).isEnabled
    }

    @MainActor
    var preferred: KeyboardPackLanguage? {
        guard #available(iOS 26.0, *), let language, allowsSelection else { return nil }
        for other in KeyboardPack.allCases where other != model {
            if KeyboardPackSettings(other, defaults: defaults).language != nil { return nil }
        }
        return language
    }

    @MainActor
    func active(hasFiles: @autoclosure () -> Bool) -> KeyboardPackLanguage? {
        guard let preferred, hasFiles(), !loadGuard.lastLoadWasInterrupted else { return nil }
        return preferred
    }

    @MainActor
    func switchLanguage(to locale: String?) {
        guard preferred != nil, let locale,
            let choice = model.languages.first(where: { $0.locale == locale })
        else { return }
        language = choice
    }
}
