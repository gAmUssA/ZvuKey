import SwiftUI

/// Where the keyboard's own dictation is recognized, as Settings can tell from the app.
enum KeyboardSpeechRoute: Equatable {
    /// In the keyboard itself. The name is nil for an engine only the keyboard picks.
    case inKeyboard(String?)
    case opensApp

    struct State {
        var osMajorVersion = KeyboardSelfDictation.firstVersion
        var gigaAM: GigaAMModel?
        var hasDevCopy = false
        var needsApp = false
        var picksOwnEngine = false
        var loadedModel: KeyboardParakeetPlan.Model?
    }

    init(_ state: State) {
        self = Self.resolve(state)
    }

    private static func resolve(_ state: State) -> KeyboardSpeechRoute {
        guard state.osMajorVersion >= KeyboardSelfDictation.firstVersion else { return .opensApp }
        if let gigaAM = state.gigaAM {
            return gigaAM == .developer && state.hasDevCopy ? .inKeyboard(gigaAM.name) : .opensApp
        }
        if state.needsApp { return .opensApp }
        if state.picksOwnEngine { return .inKeyboard(nil) }
        switch state.loadedModel {
        case .parakeetV2: return .inKeyboard(DictationRecognizer.parakeetV2.name)
        case .parakeetUltra: return .inKeyboard(DictationRecognizer.parakeetUltra.name)
        case nil: return .inKeyboard(DictationRecognizer.appleSpeech.name)
        }
    }

    static func current(defaults: UserDefaults? = KeyboardBridge.sharedDefaults) -> KeyboardSpeechRoute {
        let languages = LanguageSettings(defaults: defaults)
        let parakeet = KeyboardParakeetSettings(defaults: defaults)
        var loaded = KeyboardParakeetPlan.current(defaults: defaults).modelChoice?.model
        // Until the keyboard says its model is ready, it uses Apple's recognition.
        if parakeet.keyboardState?.state != .ready || parakeet.keyboardStateIsMultilingual != loaded?.isMultilingual {
            loaded = nil
        }
        return KeyboardSpeechRoute(State(
            osMajorVersion: ProcessInfo.processInfo.operatingSystemVersion.majorVersion,
            gigaAM: languages.gigaAMChoice()?.model,
            hasDevCopy: languages.keyboardDevEnabled,
            needsApp: languages.keyboardNeedsHex(),
            picksOwnEngine: CohereNanoSettings(defaults: defaults).isEnabled
                || TwoLanguageDictationSettings(defaults: defaults).isEnabled,
            loadedModel: loaded
        ))
    }

    var label: String {
        switch self {
        case let .inKeyboard(name?): name
        case .inKeyboard(nil): String(localized: "Its own model")
        case .opensApp: String(localized: "Opens ZvuKey")
        }
    }
}

extension SpeechModelActivity {
    /// Home's line under Dictation: the model and where it runs, or what it is waiting for.
    func homeLine(active: String, remote: String?) -> String {
        switch self {
        case .needed, .preparing, .failed: return title
        case .ready, .permission, .recording, .transcribing, .verifyingCopy: break
        }
        if let remote { return String(localized: "\(remote) · Remote dictation") }
        return String(localized: "\(active) · On this iPhone")
    }
}

/// Settings › Dictation starts here: what recognizes speech in the app and in the keyboard,
/// and a menu of the models already on this iPhone.
struct SpeechModelSummary: View {
    let dictation: DictationController
    /// Changes when a setting below may have moved the keyboard to another engine.
    let refresh: Int
    let openModels: () -> Void
    @State private var downloads = GigaAMDownloads.shared
    @State private var route = KeyboardSpeechRoute.current()

    private var activity: SpeechModelActivity {
        dictation.speechModelActivity(verifyingCopy: downloads.preparingKeyboard)
    }

    private var remote: String? {
        let astra = AstraDictation()
        return astra.isEnabled ? astra.provider.name : nil
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            SpeechModelStatusCard(activity: activity, prepare: { dictation.prepareModel() }, rows: {
                SettingsDivider()
                HStack(spacing: 12) {
                    SettingsRowLabel(title: String(localized: "In the keyboard"))
                    Spacer(minLength: 8)
                    Text(route.label)
                        .foregroundStyle(HexTheme.textMuted)
                        .multilineTextAlignment(.trailing)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .frame(minHeight: 48)
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("dictation-keyboard-route")

                SettingsDivider()
                HStack(spacing: 12) {
                    SettingsRowLabel(title: String(localized: "Change model"))
                    Spacer(minLength: 8)
                    modelMenu
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 6)
                .frame(minHeight: 48)
            })
            Text(footer)
                .font(.footnote)
                .foregroundStyle(HexTheme.textMuted)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, 12)
        }
        .onAppear {
            if SettingsSnapshotFixture.gigaAMState == nil { downloads.refresh() }
            route = .current()
        }
        .onChange(of: refresh) { route = .current() }
        .onChange(of: activity.announcement) { route = .current() }
    }

    private var footer: String {
        if let remote {
            return String(localized: """
            Remote dictation is on: recordings go to \(remote). Turn it off in Labs to keep them on this iPhone.
            """)
        }
        return String(localized: """
        Speech is recognized on this iPhone. If a model can’t load, ZvuKey goes back to the standard one.
        """)
    }

    private var choice: String {
        if dictation.englishOnly { return String(localized: "English only") }
        return dictation.selectedGigaAM?.name ?? String(localized: "Standard")
    }

    private var modelMenu: some View {
        Menu {
            item(nil, String(localized: "Standard speech models"))
            ForEach(GigaAMModel.allCases.filter(downloads.installed.contains), id: \.self) { model in
                item(model, model.name)
            }
            Divider()
            Button(action: openModels) {
                Label("Download or remove models", systemImage: "arrow.down.circle")
            }
        } label: {
            SettingsMenuValue(value: choice)
        }
        .accessibilityLabel(Text("Change model"))
        .accessibilityValue(Text(choice))
        .accessibilityIdentifier("dictation-change-model")
    }

    private func item(_ model: GigaAMModel?, _ name: String) -> some View {
        Button { dictation.selectGigaAM(model) } label: {
            if !dictation.englishOnly, dictation.selectedGigaAM == model {
                Label(name, systemImage: "checkmark")
            } else {
                Text(name)
            }
        }
        .disabled(!activity.allowsSelection)
    }
}
