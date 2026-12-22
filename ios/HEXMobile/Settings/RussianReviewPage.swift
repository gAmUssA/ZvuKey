import SwiftUI

struct RussianReviewRow: View {
    let style: DictationStyle
    @State private var isOpen = SettingsSnapshotFixture.scene == "settings-dictation-review"
    @State private var enabled = RussianReviewSettings().isEnabled

    var body: some View {
        Button {
            isOpen = true
        } label: {
            SettingsLinkLabel(
                title: String(localized: "Russian dictation review"),
                detail: enabled ? String(localized: "On") : String(localized: "Off")
            )
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("dictation.review")
        .navigationDestination(isPresented: $isOpen) {
            RussianReviewPage(style: style, downloads: RussianDownloads.punctuation)
        }
        .onAppear { enabled = RussianReviewSettings().isEnabled }
    }
}

struct RussianReviewPage: View {
    let style: DictationStyle
    let downloads: RussianPunctuationDownload
    var settings = RussianReviewSettings()
    @State private var enabled = false
    @State private var terms = false
    private var lowercase: Bool { DictationLowercaseSettings().isEnabled }

    var body: some View {
        SettingsPageScaffold(title: "Russian dictation review") {
            SettingsCard {
                SettingsToggleRow(
                    title: String(localized: "Review after dictation"),
                    detail: String(localized: "Suggest punctuation and capitals for short Russian phrases."),
                    isOn: Binding(get: { enabled }, set: { enabled = $0; settings.isEnabled = $0 }),
                    allowsLabelTap: true
                )
                .accessibilityIdentifier("review.enabled")
                SettingsDivider()
                SettingsToggleRow(
                    title: String(localized: "Developer terms"),
                    detail: String(localized: "Suggest spellings like GitHub, Docker and TestFlight."),
                    isOn: Binding(get: { terms }, set: { terms = $0; settings.developerTerms = $0 }),
                    allowsLabelTap: true
                )
                .accessibilityIdentifier("review.developerTerms")
                .disabled(!enabled || lowercase)
            }
            .disabled(!downloads.available)
            if style == .verbatim {
                note("Choose a style other than Verbatim to see suggestions.")
            } else if KeyboardIncognito.isOn() {
                note("Review is paused in Incognito.")
            } else if lowercase {
                note("Lowercase keeps capitals and developer terms off.")
            }
            note("""
                Dictate on this device. If a suggestion is ready, tap Review above the keys. \
                Only Apply changes your text. Tap Undo to restore the original.
                """)
            example
            SettingsCard {
                VStack(alignment: .leading, spacing: 10) {
                    Label("More punctuation", systemImage: "text.quote")
                        .font(.headline)
                    note("""
                        The optional RUPunct model finds more commas and question marks. \
                        ZvuKey downloads it from Hugging Face. Your text stays on this iPhone.
                        """)
                    RussianPackControls(downloads: downloads)
                }
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .foregroundStyle(HexTheme.textBase)
        .onAppear {
            enabled = settings.isEnabled
            terms = settings.developerTerms
        }
    }

    private var example: some View {
        let input = lowercase ? "я думаю что пора обновить докер." : "Я думаю что пора обновить докер."
        let options = RussianReviewOptions(
            capitalize: !lowercase, endsWithPeriod: true, developerTerms: enabled && terms && !lowercase,
            mayReplacePeriod: false
        )
        let proposed = RussianDictationReview(input, options: options)?.suggestion()
        return SettingsCard {
            VStack(alignment: .leading, spacing: 8) {
                Text("Example").font(.headline)
                Text(verbatim: input).foregroundStyle(HexTheme.textMuted)
                if let proposed {
                    Label {
                        Text(verbatim: proposed)
                    } icon: {
                        Image(systemName: "arrow.turn.down.right")
                            .foregroundStyle(HexTheme.success)
                    }
                    .accessibilityIdentifier("review.example")
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(16)
        }
    }

    private func note(_ text: LocalizedStringKey) -> some View {
        Text(text)
            .font(.subheadline)
            .foregroundStyle(HexTheme.textMuted)
            .fixedSize(horizontal: false, vertical: true)
    }
}
