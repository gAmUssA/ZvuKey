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
    var downloadSize: String {
        switch self {
        case .english: KeyboardParakeetDownload.format(KeyboardParakeetDownload.bytes)
        case .multilingual: ParakeetUltraTranscriber.downloadSize
        }
    }

    @MainActor
    var detail: String {
        switch self {
        case .english:
            String(localized: "English only. Download size is \(downloadSize).")
        case .multilingual:
            String(localized: """
            Parakeet Ultra covers 25 European languages. You can mix Russian and English \
            in one sentence. Download size is \(downloadSize).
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
        if self == .english {
            DictationController.shared.startKeyboardParakeetDownloadIfWanted()
        } else {
            Task {
                guard Self.current == .multilingual else { return }
                await KeyboardParakeetDownload.shared.stop()
            }
        }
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

struct SpeechModelMobileDataButton: View {
    let model: SpeechModelChoice
    let start: () -> Void

    var body: some View {
        Button(action: start) {
            Label("Use mobile data (\(model.downloadSize))", systemImage: "antenna.radiowaves.left.and.right")
                .font(.subheadline.weight(.semibold))
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .frame(minHeight: 44)
                .foregroundStyle(HexTheme.agentBlue)
                .background(HexTheme.agentBlue.opacity(0.12), in: RoundedRectangle(cornerRadius: 12))
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityHint("Allows mobile data for this download only.")
        .accessibilityIdentifier(model == .english
            ? "keyboard-parakeet-use-mobile-data" : "multilingual-model-use-mobile-data")
    }
}

struct SpeechModelChoiceRow<Status: View>: View {
    let choice: SpeechModelChoice
    let onSelect: (SpeechModelChoice) -> Void
    @ViewBuilder var status: Status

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
            status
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
            Uses Parakeet V2 when ready or Apple Speech on this iPhone. For a single recording, \
            slide from the waveform to English once.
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
        let (title, detail) = dictation.englishOnly
            ? (String(localized: "English only"),
               String(localized: "Turn off English only to change your saved speech model."))
            : (dictation.engine.displayName,
               String(localized: """
                   ZvuKey transcribes when you stop. Select Standard speech models to restore \
                   your other speech settings.
                   """))
        SettingsCard {
            SettingsRowLabel(title: title, detail: detail)
                .padding(16)
        }
    }
}
