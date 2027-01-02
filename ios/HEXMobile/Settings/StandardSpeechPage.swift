import SwiftUI

/// GigaAM can be saved for Russian and English while a different language uses Parakeet.
struct StandardSpeechControls {
    let offersStandard: Bool
    let showsParakeet: Bool

    init(saved: GigaAMModel?, engine: DictationEngine, englishOnly: Bool, deferred: Bool) {
        offersStandard = englishOnly || saved != nil
        showsParakeet = !deferred && !englishOnly && !engine.isGigaAM
    }
}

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
            let controls = StandardSpeechControls(
                saved: dictation.selectedGigaAM, engine: dictation.engine,
                englishOnly: dictation.englishOnly, deferred: dictation.speechDeferred
            )
            SpeechModelStatusCard(activity: activity, showReady: controls.showsParakeet) {
                dictation.prepareModel()
            }
            if controls.offersStandard, controls.showsParakeet {
                SettingsNote("GigaAM applies to Russian and English. Other languages use the standard models.")
            } else {
                SettingsNote("ZvuKey chooses Apple Speech or Parakeet based on your language and available memory.")
            }
            if controls.offersStandard {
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
            }
            if controls.showsParakeet {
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

extension StandardSpeechControls {
    @MainActor static func notice(for dictation: DictationController) -> String? {
        let ultra = dictation.multilingualDownload
        let keyboard = KeyboardParakeetDownload.shared
        return notice(
            ultra: ultra.state, fraction: ultra.fraction, english: keyboard.state,
            waitingForWiFi: !dictation.speechDeferred && !dictation.englishOnly && !dictation.engine.isGigaAM
                && KeyboardParakeetSettings().isOn && SpeechModelChoice.current == .english
                && KeyboardParakeetStatus.offersMobileData(
                    state: keyboard.state, downloaded: keyboard.isDownloaded, hold: keyboard.hold
                )
        )
    }

    static func notice(
        ultra: ParakeetUltraDownload.State, fraction: Double?, english: KeyboardParakeetDownload.State,
        waitingForWiFi: @autoclosure () -> Bool
    ) -> String? {
        let prefix = DictationRecognizer.parakeetUltra.name + " · "
        switch ultra {
        case .waitingForWiFi: return prefix + String(localized: "Waiting for Wi-Fi")
        case .downloading: return prefix + ModelDownloadStatus.transferLabel(fraction ?? 0)
        case .failed: return prefix + String(localized: "Needs attention")
        case .waiting: return prefix + String(localized: "Download interrupted")
        case .loading: return String(localized: "Preparing Parakeet Ultra")
        case .idle: break
        }
        let englishPrefix = DictationRecognizer.parakeetV2.name + " · "
        switch english {
        case let .downloading(progress): return englishPrefix + ModelDownloadStatus.transferLabel(progress)
        case .failed: return englishPrefix + String(localized: "Needs attention")
        case .idle: return waitingForWiFi() ? englishPrefix + String(localized: "Waiting for Wi-Fi") : nil
        }
    }
}
