import SwiftUI

struct DictationResultDetails: View {
    let result: DictationResult
    @Environment(\.dynamicTypeSize) private var typeSize
    private var stats: DictationStats { result.stats }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            timings
            Divider()
            row("Engine", value: stats.engineName ?? String(localized: "Unavailable"))
            row("Speech model", value: stats.modelName ?? String(localized: "Not reported"))
            row("Dictation language", value: SpeechLanguagePicker.displayName(for: stats.language))
            let rate = SystemAudioManager.recordingSampleRate / 1000
            row("Format", value: String(localized: "WAV · \(rate) kHz · Mono"))
        }
        .padding(16)
        .background(HexTheme.layer02, in: RoundedRectangle(cornerRadius: HexTheme.cardRadius))
        VStack(alignment: .leading, spacing: 6) {
            Text("Transcript")
                .font(.subheadline.weight(.medium))
                .foregroundStyle(HexTheme.textMuted)
                .accessibilityAddTraits(.isHeader)
            Text(verbatim: result.text)
                .lineSpacing(3)
                .textSelection(.enabled)
                .privacySensitive()
                .accessibilityIdentifier("dictation.test.transcript")
            if let original = result.beforeFormatting {
                DisclosureGroup {
                    Text(verbatim: original)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .textSelection(.enabled)
                        .privacySensitive()
                        .accessibilityIdentifier("dictation.test.original")
                } label: {
                    Text("Before formatting")
                        .font(.subheadline.weight(.medium))
                        .frame(minHeight: 44)
                        .accessibilityIdentifier("dictation.test.formatting")
                }
                .tint(HexTheme.agentBlue)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var timings: some View {
        let layout = typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: 14))
            : AnyLayout(HStackLayout(alignment: .top, spacing: 12))
        return layout {
            metric("Recording", value: stats.durationLabel, icon: "waveform")
            metric("After Stop", value: String(localized: "\(stats.milliseconds) ms"), icon: "stopwatch")
        }
    }

    private func metric(_ title: LocalizedStringKey, value: String, icon: String) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Group {
                if typeSize.isAccessibilitySize {
                    Text(title)
                } else {
                    Label(title, systemImage: icon)
                }
            }
            .font(.footnote.weight(.medium))
            .foregroundStyle(HexTheme.agentBlue)
            Text(verbatim: value)
                .font(.system(.title2, design: .rounded, weight: .semibold))
                .monospacedDigit()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }

    private func row(_ title: LocalizedStringKey, value: String) -> some View {
        SettingsAdaptiveRow {
            Text(title).foregroundStyle(HexTheme.textMuted)
        } control: {
            Text(verbatim: value).multilineTextAlignment(.trailing)
        }
        .font(.subheadline)
        .accessibilityElement(children: .combine)
    }
}
