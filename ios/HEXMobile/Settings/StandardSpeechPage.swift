import SwiftUI

struct StandardSpeechPage: View {
    let dictation: DictationController
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var keyboardParakeet = KeyboardParakeetSettings().isOn
    private let keyboardParakeetFits = KeyboardParakeetSettings.fits()
    /// Parakeet V2 or Ultra, on iPhones with the memory for either.
    @State private var speechModel = SpeechModelChoice.current

    var body: some View {
        SettingsPageScaffold(title: "Standard speech models") {
            let activity = dictation.speechModelActivity(verifyingCopy: GigaAMDownloads.shared.preparingKeyboard)
            SpeechModelStatusCard(activity: activity, showReady: dictation.selectedGigaAM == nil) {
                dictation.prepareModel()
            }
            SettingsNote("ZvuKey chooses Apple Speech or Parakeet based on your language and available memory.")
            if dictation.englishOnly || dictation.selectedGigaAM != nil {
                if dictation.englishOnly {
                    SettingsNote("Choosing a model turns off English only.")
                }
                SettingsCard {
                    Button {
                        guard activity.allowsSelection else { return }
                        dictation.selectGigaAM(nil)
                    } label: {
                        Text("Use standard speech models")
                            .frame(maxWidth: .infinity, minHeight: 50)
                            .contentShape(Rectangle())
                    }
                    .disabled(!activity.allowsSelection)
                    .accessibilityIdentifier("dictation.standard.use")
                }
            } else if !dictation.speechDeferred {
                SettingsSectionHeader(title: "Parakeet")
                keyboardSpeechSettings
                    .disabled(!activity.allowsSelection)
            }
        }
        .onAppear {
            keyboardParakeet = KeyboardParakeetSettings().isOn
            speechModel = SpeechModelChoice.current
        }
    }

    private var keyboardSpeechSettings: some View {
        SettingsCard {
            SettingsToggleRow(
                title: String(localized: "Speech model in keyboard"),
                detail: keyboardParakeetFits
                    ? String(localized: "Until it's ready, the keyboard uses Apple's speech recognition")
                    : String(localized: "Needs an iPhone with 6 GB of memory or more"),
                isOn: Binding(get: { keyboardParakeet }, set: { enabled in
                    guard keyboardParakeetFits, enabled != keyboardParakeet else { return }
                    keyboardParakeet = enabled
                    KeyboardParakeetSettings().isEnabled = enabled
                    dictation.keyboardParakeetChanged()
                })
            )
            .disabled(!keyboardParakeetFits)
            .accessibilityIdentifier("dictation.standard.keyboard")

            // Where the iPhone has the memory for either model (the switch above says why not).
            if keyboardParakeetFits {
                SettingsDivider()

                SpeechModelChoiceRow(choice: speechModel, onSelect: selectSpeechModel) {
                    if speechModel == .multilingual {
                        MultilingualModelStatus(
                            download: dictation.multilingualDownload,
                            retry: dictation.retryMultilingualParakeet,
                            turnOff: { selectSpeechModel(.english) },
                            useMobileData: dictation.useMobileDataForMultilingualParakeet
                        )
                    }
                    if keyboardParakeet {
                        KeyboardParakeetStatus(
                            download: KeyboardParakeetDownload.shared,
                            multilingual: speechModel == .multilingual
                        )
                    }
                }
            }
        }
    }

    private func selectSpeechModel(_ choice: SpeechModelChoice) {
        choice.select()
        withAnimation(HexMotion.settleAnimation(reduceMotion: reduceMotion)) {
            speechModel = SpeechModelChoice.current
        }
    }
}
