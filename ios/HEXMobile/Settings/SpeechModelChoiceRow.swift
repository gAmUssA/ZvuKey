import SwiftUI

/// Keep the stored choices compatible with the original English and Multilingual switch.
enum SpeechModelChoice: String, CaseIterable, Hashable {
    case english
    case multilingual

    static var current: SpeechModelChoice {
        MultilingualParakeetSettings().isEnabled ? .multilingual : .english
    }

    var label: String {
        switch self {
        case .english: DictationRecognizer.parakeetV2.name
        case .multilingual: DictationRecognizer.parakeetUltra.name
        }
    }

    @MainActor
    var detail: String {
        switch self {
        case .english:
            let size = KeyboardParakeetDownload.format(KeyboardParakeetDownload.bytes)
            return String(localized: "English only. Download size over Wi-Fi is \(size).")
        case .multilingual:
            return String(localized: """
                Parakeet Ultra covers 25 European languages. You can mix Russian and English \
                in one sentence. Download size over Wi-Fi is \(ParakeetUltraTranscriber.downloadSize).
                """)
        }
    }

    /// Picked in Settings: Multilingual downloads beside the engine Hex dictates with, on Wi-Fi
    /// or after Use mobile data; English stops that download (deleted unless complete) and gets
    /// English's model as Speech model in keyboard does. The model picked before stays, and keeps
    /// dictating English, until the new one is downloaded and has loaded once (`unpicked`).
    /// Use mobile data was for the other model's download: this one asks again.
    @MainActor
    func select() {
        guard self != Self.current else { return }
        SpeechModelDownloadNetwork.shared.forgetMobileData()
        MultilingualParakeetSettings().isEnabled = self == .multilingual
        DictationController.shared.multilingualParakeetChanged()
        DictationController.shared.startKeyboardParakeetDownloadIfWanted()
    }
}

extension SpeechModelChoice {
    /// The model to remove now, if any: Settings › Dictation › Model keeps only the picked one,
    /// but the other goes only once the picked one is downloaded and has loaded once (in Hex
    /// or the keyboard), so nobody is left with neither; a download that fails or stops leaves
    /// the other in place and in use. Never one Hex itself dictates with now.
    static func unpicked(
        picked: SpeechModelChoice,
        englishDownloaded: Bool,
        englishLoaded: Bool,
        multilingualDownloaded: Bool,
        multilingualLoaded: Bool,
        hexDictatesWith: KeyboardParakeetPlan.Model?
    ) -> KeyboardParakeetPlan.Model? {
        switch picked {
        case .multilingual:
            guard englishDownloaded, multilingualDownloaded, multilingualLoaded, hexDictatesWith != .parakeetV2 else { return nil }
            return .parakeetV2
        case .english:
            guard multilingualDownloaded, englishDownloaded, englishLoaded, hexDictatesWith != .parakeetUltra else { return nil }
            return .parakeetUltra
        }
    }
}

/// The model picker describes the download before the user changes models.
struct SpeechModelChoiceRow: View {
    let choice: SpeechModelChoice
    let onSelect: (SpeechModelChoice) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            SettingsAdaptiveRow(title: String(localized: "Model")) {
                SettingsSegments(
                    items: SpeechModelChoice.allCases,
                    selected: choice,
                    label: \.label,
                    onSelect: onSelect
                )
            }
            Text(choice.detail)
                .font(.subheadline)
                .foregroundStyle(HexTheme.textMuted)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier("speech-model-choice-detail")
            Text("Other languages use Apple's speech recognition. Switching models downloads the new one and removes the old.")
                .font(.footnote)
                .foregroundStyle(HexTheme.textFaint)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
    }
}

struct EnglishOnlyRow: View {
    let dictation: DictationController

    static func detail(remote: Bool) -> String {
        if remote {
            return String(localized: """
                Remote dictation is on. Turn it off in Labs to keep all recordings on this iPhone.
                """)
        }
        return String(localized: """
            For whole sentences in English. Uses Parakeet V2 when ready or Apple Speech on this iPhone.
            """)
    }

    var body: some View {
        SettingsToggleRow(
            title: String(localized: "English only"),
            detail: Self.detail(remote: AstraDictation().isEnabled),
            isOn: Binding(get: { dictation.englishOnly }, set: dictation.setEnglishOnly),
            allowsLabelTap: true
        )
        .accessibilityIdentifier("dictation-english-only")
    }
}

struct SpeechModelNote: View {
    let dictation: DictationController

    var body: some View {
        if dictation.englishOnly {
            SettingsCard {
                SettingsRowLabel(
                    title: String(localized: "English only"),
                    detail: String(localized: "Turn off English only to change your saved speech model.")
                )
                .padding(16)
            }
        } else {
            SettingsCard {
                SettingsRowLabel(
                    title: dictation.engine.displayName,
                    detail: String(localized: """
                        ZvuKey transcribes when you stop. Select Standard speech models to restore \
                        your other speech settings.
                        """)
                )
                .padding(16)
            }
        }
    }
}
