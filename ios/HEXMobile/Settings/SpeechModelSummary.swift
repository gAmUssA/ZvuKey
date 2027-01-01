import SwiftUI

/// Where the keyboard's own dictation is recognized, as Settings can tell from the app.
enum KeyboardSpeechRoute: Equatable {
    /// In the keyboard itself. The name is nil for an engine only the keyboard picks.
    case inKeyboard(String?)
    case opensApp
    case warmSession
    case languageUnavailable
    case verifyingCopy

    struct State {
        var osMajorVersion = KeyboardSelfDictation.firstVersion
        var pack: KeyboardPackChoice?
        var gigaAM: GigaAMModel?
        var hasDevCopy = false
        var needsApp = false
        var picksOwnEngine = false
        var loadedModel: KeyboardParakeetPlan.Model?
        var captureUnavailable = false
        var languageUnavailable = false
        var verifyingCopy = false

        func active(warm: Bool) -> KeyboardSpeechRoute {
            warm ? .warmSession : .resolve(self)
        }

        // Preview the cold start for Russian and English without changing the saved language or model.
        func preview(for model: GigaAMModel?) -> KeyboardSpeechRoute {
            var candidate = self
            candidate.pack = nil
            candidate.gigaAM = model
            return .resolve(candidate)
        }
    }

    static func resolve(_ state: State) -> KeyboardSpeechRoute {
        guard state.osMajorVersion >= KeyboardSelfDictation.firstVersion, !state.captureUnavailable else {
            return .opensApp
        }
        if let pack = state.pack {
            return .inKeyboard("\(pack.model.recognizer.name) · \(pack.language.name)")
        }
        if let gigaAM = state.gigaAM {
            guard gigaAM == .developer else { return .opensApp }
            if state.verifyingCopy { return .verifyingCopy }
            return state.hasDevCopy ? .inKeyboard(gigaAM.name) : .opensApp
        }
        if state.needsApp { return state.languageUnavailable ? .languageUnavailable : .opensApp }
        if state.picksOwnEngine { return .inKeyboard(nil) }
        switch state.loadedModel {
        case .parakeetV2: return .inKeyboard(DictationRecognizer.parakeetV2.name)
        case .parakeetUltra: return .inKeyboard(DictationRecognizer.parakeetUltra.name)
        case nil: return .inKeyboard(DictationRecognizer.appleSpeech.name)
        }
    }

    static func snapshot(
        defaults: UserDefaults? = KeyboardBridge.sharedDefaults,
        devCopyReady: Bool, pack: KeyboardPackChoice? = nil
    ) -> State {
        let languages = LanguageSettings(defaults: defaults)
        let parakeet = KeyboardParakeetSettings(defaults: defaults)
        var loaded = KeyboardParakeetPlan.current(defaults: defaults).modelChoice?.model
        // Until the keyboard says its model is ready, it uses Apple's recognition.
        if parakeet.keyboardState?.state != .ready || parakeet.keyboardStateIsMultilingual != loaded?.isMultilingual {
            loaded = nil
        }
        return State(
            osMajorVersion: ProcessInfo.processInfo.operatingSystemVersion.majorVersion,
            pack: pack,
            gigaAM: languages.gigaAMChoice()?.model,
            hasDevCopy: languages.keyboardDevEnabled && devCopyReady,
            needsApp: languages.keyboardNeedsHex(),
            picksOwnEngine: CohereNanoSettings(defaults: defaults).isEnabled
                || TwoLanguageDictationSettings(defaults: defaults).isEnabled,
            loadedModel: loaded,
            captureUnavailable: KeyboardCaptureAvailability(defaults: defaults).isUnavailable
                || KeyboardSelfDictation.simulatesShortMemory(defaults),
            languageUnavailable: languages.keyboardLanguageUnavailable
        )
    }

    var label: String {
        switch self {
        case let .inKeyboard(name?): name
        case .inKeyboard(nil): String(localized: "Its own model")
        case .opensApp: String(localized: "Opens ZvuKey")
        case .warmSession: String(localized: "Uses the active mic session")
        case .languageUnavailable: String(localized: "Speech unavailable for this language")
        case .verifyingCopy: String(localized: "Verifying keyboard copy…")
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

struct SpeechModelSummary: View {
    let dictation: DictationController
    /// Changes when a setting below may have moved the keyboard to another engine.
    let refresh: Int
    let openModels: () -> Void
    @State private var downloads = GigaAMDownloads.shared
    @State private var snapshot = KeyboardSpeechRoute.State()
    @State private var expanded = false
    @State private var showsTest = false
    @Environment(\.scenePhase) private var scenePhase

    private var routes: KeyboardSpeechRoute.State {
        var state = snapshot
        state.verifyingCopy = downloads.preparingKeyboard
        return state
    }

    private var route: KeyboardSpeechRoute {
        routes.active(warm: dictation.keyboardSessionEnabled && dictation.isModelReady)
    }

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
                SettingsAdaptiveRow(title: String(localized: "In the keyboard")) {
                    Text(route.label).foregroundStyle(HexTheme.textMuted)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .frame(minHeight: 48)
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("dictation-keyboard-route")

                SettingsDivider()
                picker
                if expanded {
                    SpeechModelOptions(
                        dictation: dictation, downloads: downloads, routes: routes,
                        openModels: openModels, close: { expanded = false }
                    )
                }
                SettingsDivider()
                Button { showsTest = true } label: {
                    SettingsLinkLabel(
                        title: String(localized: "Test dictation"),
                        detail: String(localized: "Record a phrase and check the response time."),
                        icon: "waveform"
                    )
                }
                .buttonStyle(.plain)
                .disabled(!dictation.canTestDictation)
                .accessibilityIdentifier("dictation.test")
            })
            Text(footer)
                .font(.footnote)
                .foregroundStyle(HexTheme.textMuted)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, 12)
        }
        .sheet(isPresented: $showsTest) {
            DictationResultSheet(dictation: dictation)
        }
        .onAppear(perform: refreshRoutes)
        .onChange(of: scenePhase) { if scenePhase == .active { refreshRoutes() } }
        .onChange(of: refresh) { refreshRoutes() }
        .onChange(of: activity.title) { refreshRoutes() }
        .onChange(of: dictation.selectedGigaAM) { refreshRoutes() }
        .onChange(of: dictation.englishOnly) { refreshRoutes() }
        .onChange(of: dictation.dictationLanguage) { refreshRoutes() }
        .onChange(of: downloads.keyboardDevEnabled) { refreshRoutes() }
        .onChange(of: KeyboardPackDownload.tiny.activeLanguage) { refreshRoutes() }
        .onChange(of: KeyboardPackDownload.rumble.activeLanguage) { refreshRoutes() }
    }

    private func refreshRoutes() {
        let fixture = SettingsSnapshotFixture.gigaAMState != nil
        if !fixture { downloads.refresh() }
        KeyboardPackDownload.tiny.refresh()
        KeyboardPackDownload.rumble.refresh()
        let ready = downloads.keyboardDevEnabled && (fixture || KeyboardGigaAM.shared.hasCopy())
        snapshot = KeyboardSpeechRoute.snapshot(devCopyReady: ready, pack: KeyboardPackDownload.activeChoice)
    }

    private var footer: String {
        if let remote {
            return String(localized: """
            Remote dictation is on: recordings go to \(remote). Turn it off in Labs to keep them on this iPhone.
            """)
        }
        if routes.pack?.model == .rumble {
            return String(localized: """
            Rumble 2 Flash runs on this iPhone. For recordings over 8 seconds or when memory is low, \
            the keyboard can use an installed Apple model for the same language.
            """)
        }
        if routes.pack != nil {
            return String(localized: """
            TinyASR Lite runs on this iPhone. If memory runs low, the keyboard can use \
            an installed Apple model for the same language.
            """)
        }
        return String(localized: """
        Speech is recognized on this iPhone. If a model can’t load, ZvuKey goes back to the standard one.
        """)
    }

    private var choice: String {
        if let pack = routes.pack { return pack.model.recognizer.name }
        if dictation.englishOnly { return String(localized: "English only") }
        return dictation.selectedGigaAM?.name ?? String(localized: "Standard")
    }

    private var picker: some View {
        Button {
            if !expanded { refreshRoutes() }
            expanded.toggle()
        } label: {
            HStack(spacing: 8) {
                SettingsAdaptiveRow(title: String(localized: "Change model")) {
                    Text(choice).foregroundStyle(HexTheme.textMuted)
                }
                Image(systemName: expanded ? "chevron.up" : "chevron.down")
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(HexTheme.textMuted)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .frame(minHeight: 48)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text("Change model"))
        .accessibilityValue(Text(choice))
        .accessibilityIdentifier("dictation-change-model")
    }
}
