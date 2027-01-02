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
        var compactReady = false
        var captureUnavailable = false
        var languageUnavailable = false
        var verifyingCopy = false

        var standardModel: DictationRecognizer {
            if compactReady { return .compactUltra }
            switch loadedModel {
            case .parakeetV2: return .parakeetV2
            case .parakeetUltra: return .parakeetUltra
            case nil: return .appleSpeech
            }
        }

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
        return .inKeyboard(state.standardModel.name)
    }

    static func snapshot(
        defaults: UserDefaults? = KeyboardBridge.sharedDefaults,
        devCopyReady: Bool, pack: KeyboardPackChoice? = nil, compactAvailable: Bool = false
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
            compactReady: compactAvailable && parakeet.keyboardState?.state == .ready
                && parakeet.keyboardStateIsMultilingual,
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
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var downloads = GigaAMDownloads.shared
    @State private var snapshot = KeyboardSpeechRoute.State()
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

    private var downloadNotice: String? {
        var entries: [(ModelDownloadGroup.Item, ModelDownloadStatus)] = GigaAMModel.allCases.map {
            (.speech($0), downloads.status(for: $0))
        }
        for pack in KeyboardPack.allCases {
            entries.append((.keyboard(pack), pack.download.menuStatus))
        }
        if CompactUltraModel.included { entries.append((.compactUltra, CompactUltraDownload.shared.menuStatus)) }
        entries.append((.grammar, RussianDownloads.grammar.status))
        entries.append((.punctuation, RussianDownloads.punctuation.status))
        return ModelDownloadGroup.notice(for: entries) ?? StandardSpeechControls.notice(for: dictation)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if dictation.speechDeferred {
                SpeechSetupPrompt { dictation.prepareModel() }
            } else {
                SpeechModelStatusCard(activity: activity) { dictation.prepareModel() }
            }
            SettingsCard {
                NavigationLink(value: SettingsRoute.models) {
                    VStack(alignment: .leading, spacing: 10) {
                        HStack(spacing: 10) {
                            if !typeSize.isAccessibilitySize {
                                Image(systemName: "shippingbox")
                                    .foregroundStyle(HexTheme.agentBlue)
                                    .accessibilityHidden(true)
                            }
                            Text("Models and downloads")
                                .font(.headline)
                                .fixedSize(horizontal: false, vertical: true)
                                .multilineTextAlignment(.leading)
                            Spacer(minLength: 4)
                            Image(systemName: "chevron.right")
                                .font(.subheadline.weight(.medium))
                                .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                                .foregroundStyle(HexTheme.textMuted)
                                .accessibilityHidden(true)
                        }
                        if case let .ready(name) = activity, !dictation.speechDeferred {
                            summaryLine("In the app", value: name)
                        }
                        if !dictation.speechDeferred {
                            summaryLine("In the keyboard", value: route.label)
                        }
                        if let downloadNotice {
                            Text(downloadNotice)
                                .foregroundStyle(HexTheme.agentBlue)
                                .font(.footnote.monospacedDigit())
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 14)
                    .frame(minHeight: 54)
                    .foregroundStyle(HexTheme.textBase)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("dictation.models")
            }
            if let footer {
                Text(footer)
                    .font(.footnote)
                    .foregroundStyle(HexTheme.textMuted)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.horizontal, 12)
            }
        }
        .onAppear(perform: refreshRoutes)
        .onChange(of: scenePhase) { if scenePhase == .active { refreshRoutes() } }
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
        snapshot = KeyboardSpeechRoute.snapshot(
            devCopyReady: ready, pack: KeyboardPackDownload.activeChoice,
            compactAvailable: CompactUltraSettings().encoder(for: .current()) != nil
        )
    }

    private func summaryLine(_ label: LocalizedStringKey, value: String) -> some View {
        SettingsAdaptiveRow {
            Text(label).foregroundStyle(HexTheme.textMuted)
        } control: {
            Text(verbatim: value).multilineTextAlignment(.trailing)
        }
        .font(.subheadline)
    }

    private var footer: String? {
        if let remote {
            return String(localized: """
            Remote dictation is on: recordings go to \(remote). Turn it off in Labs to keep them on this iPhone.
            """)
        }
        guard case .inKeyboard = route else { return nil }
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
        return nil
    }
}

extension KeyboardSpeechRoute.State {
    func detail(for model: GigaAMModel?, canShareDev: Bool) -> String {
        let route = preview(for: model)
        switch route {
        case .inKeyboard:
            if model == .developer { return String(localized: "In the keyboard if memory allows") }
            return String(localized: "In the keyboard")
        case .opensApp where model == .developer && osMajorVersion >= KeyboardSelfDictation.firstVersion
            && canShareDev && !hasDevCopy && !captureUnavailable:
            return String(localized: "Opens ZvuKey. To stay in your text field, enable GigaAM Dev in keyboard.")
        case .opensApp, .languageUnavailable, .warmSession, .verifyingCopy:
            return route.label
        }
    }
}
