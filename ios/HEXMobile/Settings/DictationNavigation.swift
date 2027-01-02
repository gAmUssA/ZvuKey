import Foundation

/// App choices also serve active mic sessions. Keyboard experiments have their own selection.
enum SpeechModelDestination: Hashable {
    case standard
    case gigaAM(GigaAMModel)
    case keyboardPack(KeyboardPack)
    case compactUltra

    static let app: [Self] = [.standard, .gigaAM(.developer), .gigaAM(.multilingual)]

    static func keyboard(includingCompact: Bool) -> [Self] {
        KeyboardPack.allCases.map(keyboardPack) + (includingCompact ? [.compactUltra] : [])
    }

    static func appSelection(
        gigaAM: GigaAMModel?, installed: Set<GigaAMModel>, englishOnly: Bool
    ) -> Self? {
        guard !englishOnly else { return nil }
        guard let gigaAM else { return .standard }
        return installed.contains(gigaAM) ? .gigaAM(gigaAM) : nil
    }

    var identifier: String {
        switch self {
        case .standard: "dictation-model-standard"
        case let .gigaAM(model): "dictation-model-" + model.rawValue
        case .keyboardPack(.tinyASR): "dictation.tinyASR"
        case .keyboardPack(.rumble): "dictation.rumble"
        case .compactUltra: "dictation.compactUltra"
        }
    }
}

enum SettingsRoute: Hashable {
    case page(SettingsPage)
    case models
    case model(SpeechModelDestination)
    case language, microphone, formatting, vocabulary
    case grammar, review

    static func path(to model: SpeechModelDestination) -> [Self] {
        [.page(.dictation), .models, .model(model)]
    }

    /// The keyboard requests Dictation when translation needs a language download.
    static func keyboardLink(to page: SettingsPage) -> [Self] {
        page == .dictation ? [.page(.dictation), .language] : [.page(page)]
    }

    static func initialPath(scene: String?, includingCompact: Bool) -> [Self] {
        guard let scene, scene.hasPrefix("settings-"),
              let name = scene.dropFirst("settings-".count).split(separator: "-").first,
              let page = SettingsPage(rawValue: String(name)) else { return [] }
        guard page == .dictation else { return [.page(page)] }
        if scene.hasPrefix("settings-dictation-model-") { return path(to: .standard) }
        if scene.hasPrefix("settings-dictation-gigaam") { return path(to: .gigaAM(.developer)) }
        if scene.hasPrefix("settings-dictation-compact"), includingCompact { return path(to: .compactUltra) }
        switch scene {
        case "settings-dictation-models", "settings-dictation-models-end": return [.page(page), .models]
        case "settings-dictation-review": return [.page(page), .review]
        default: return [.page(page)]
        }
    }
}
