import Foundation

/// Single choice for live dictation feedback on iOS 26+: off, preview in the keyboard bar,
/// or typing live into the text field. Backed by `LiveDictationSettings`'s existing keys so
/// existing preferences migrate without data loss.
enum LiveDictationMode: String, CaseIterable {
    case off
    case preview
    case typeIntoField

    var label: String {
        switch self {
        case .off: String(localized: "Off")
        case .preview: String(localized: "In bar")
        case .typeIntoField: String(localized: "Into field")
        }
    }

    var detail: String? {
        switch self {
        case .off, .preview: nil
        case .typeIntoField: String(localized: "Words can change until you stop")
        }
    }

    static func read(from settings: LiveDictationSettings = LiveDictationSettings()) -> LiveDictationMode {
        if settings.typesIntoField { return .typeIntoField }
        if settings.showsPreview { return .preview }
        return .off
    }

    func write(to settings: LiveDictationSettings = LiveDictationSettings()) {
        switch self {
        case .off:
            settings.showsPreview = false
            settings.typesIntoField = false
        case .preview:
            settings.showsPreview = true
            settings.typesIntoField = false
        case .typeIntoField:
            settings.showsPreview = false
            settings.typesIntoField = true
        }
    }
}
