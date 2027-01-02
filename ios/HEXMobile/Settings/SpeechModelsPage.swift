import SwiftUI

struct SpeechModelsPage: View {
    let dictation: DictationController
    @Environment(\.scenePhase) private var scenePhase
    private let downloads = GigaAMDownloads.shared

    private var activity: SpeechModelActivity {
        dictation.speechModelActivity(verifyingCopy: downloads.preparingKeyboard)
    }

    private var selected: SpeechModelDestination? {
        SpeechModelDestination.appSelection(
            gigaAM: dictation.selectedGigaAM, installed: downloads.installed, englishOnly: dictation.englishOnly
        )
    }

    var body: some View {
        SettingsPageScaffold(title: "Models and downloads") {
            SpeechModelStatusCard(activity: activity) { dictation.prepareModel() }
            if dictation.englishOnly {
                SettingsNote("Turn off English only in Language and translation to resume your saved model.")
            }
            if AstraDictation().isEnabled {
                SettingsNote("Remote dictation is on. Turn it off in Labs to keep all recordings on this iPhone.")
            }

            SettingsSectionHeader(title: "App and active mic sessions")
            modelList(SpeechModelDestination.app)
            SettingsSectionHeader(title: "Keyboard only · Experimental")
            modelList(SpeechModelDestination.keyboard(includingCompact: CompactUltraModel.included))
            if let pack = KeyboardPackDownload.activeChoice {
                Button {
                    guard activity.allowsSelection else { return }
                    pack.model.download.select(nil)
                } label: {
                    Text("Turn off \(pack.model.recognizer.name)")
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .contentShape(Rectangle())
                }
                .disabled(!activity.allowsSelection)
                .accessibilityIdentifier("dictation.keyboard.default")
            }
            SettingsNote("These models run in the keyboard when the mic session is off.")
                .padding(.horizontal, 12)

            SettingsSectionHeader(title: "Downloads")
            SettingsCard { SpeechPackNetworkRow() }
            ModelFilesCard(downloads: downloads, ultra: dictation.multilingualDownload)
            SettingsSectionHeader(title: "Russian text packs")
            SettingsCard {
                writingPack(.grammar, status: RussianDownloads.grammar.status)
                SettingsDivider()
                writingPack(.punctuation, status: RussianDownloads.punctuation.status)
            }
        }
        .onAppear(perform: refresh)
        .onChange(of: scenePhase) { if scenePhase == .active { refresh() } }
    }

    private func refresh() {
        if SettingsSnapshotFixture.gigaAMState == nil { downloads.refresh() }
        for pack in KeyboardPack.allCases { pack.download.refresh() }
        if CompactUltraModel.included { CompactUltraDownload.shared.refresh() }
        RussianDownloads.grammar.refresh()
        RussianDownloads.punctuation.refresh()
    }

    private func modelList(_ models: [SpeechModelDestination]) -> some View {
        SettingsCard {
            ForEach(models, id: \.self) { model in
                if model != models.first { SettingsDivider() }
                let row = entry(for: model)
                NavigationLink(value: SettingsRoute.model(model)) { row }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(row.selected ? .isSelected : [])
                    .accessibilityIdentifier(model.identifier)
            }
        }
    }

    private func entry(for model: SpeechModelDestination) -> ModelRow {
        switch model {
        case .standard:
            ModelRow(
                title: String(localized: "Standard speech models"), detail: standardDetail,
                selected: selected == .standard
            )
        case let .gigaAM(choice):
            ModelRow(
                title: choice.name,
                detail: downloads.status(for: choice).menuDetail(
                    available: String(localized: "Russian and English") + " · "
                        + KeyboardParakeetDownload.format(choice.artifact.bytes)
                ),
                selected: selected == model
            )
        case let .keyboardPack(pack):
            ModelRow(
                title: pack.recognizer.name, detail: pack.download.menuDetail,
                selected: pack.download.activeLanguage != nil
            )
        case .compactUltra:
            compactRow
        }
    }

    private var compactRow: ModelRow {
        let compact = CompactUltraDownload.shared
        return ModelRow(
            title: "Compact Ultra",
            detail: compact.menuStatus.menuDetail(available: String(localized: "Requires Parakeet Ultra")),
            selected: compact.enabled && compact.installed
        )
    }

    private var standardDetail: String {
        let ultra = dictation.multilingualDownload
        let prefix = DictationRecognizer.parakeetUltra.name + " · "
        switch ultra.state {
        case .waitingForWiFi: return prefix + String(localized: "Waiting for Wi-Fi")
        case .downloading: return prefix + ModelDownloadStatus.transferLabel(ultra.fraction ?? 0)
        case .failed, .waiting: return prefix + String(localized: "Download interrupted")
        case .loading: return String(localized: "Preparing Parakeet Ultra")
        case .idle: break
        }
        let keyboard = KeyboardParakeetDownload.shared
        let english = DictationRecognizer.parakeetV2.name + " · "
        if case let .downloading(progress) = keyboard.state {
            return english + ModelDownloadStatus.transferLabel(progress)
        }
        if case .failed = keyboard.state { return english + String(localized: "Download interrupted") }
        if waitingForWiFi(keyboard) { return english + String(localized: "Waiting for Wi-Fi") }
        return KeyboardParakeetSettings.fits()
            ? String(localized: "Apple Speech, Parakeet V2 and Ultra")
            : DictationRecognizer.appleSpeech.name
    }

    private func waitingForWiFi(_ keyboard: KeyboardParakeetDownload) -> Bool {
        guard !dictation.speechDeferred, !dictation.englishOnly, !dictation.engine.isGigaAM,
              KeyboardParakeetSettings().isOn, SpeechModelChoice.current == .english else { return false }
        return KeyboardParakeetStatus.offersMobileData(
            state: keyboard.state, downloaded: keyboard.isDownloaded, hold: keyboard.hold
        )
    }

    private func writingPack(_ kind: RussianPackKind, status: ModelDownloadStatus) -> some View {
        let purpose = kind == .grammar ? String(localized: "Quick Fix") : String(localized: "Dictation review")
        let detail = status.menuDetail(available: kind.transferSize)
        return NavigationLink(value: kind == .grammar ? SettingsRoute.grammar : .review) {
            ModelRow(title: kind.name, detail: purpose + " · " + detail, selected: false)
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("dictation.model." + kind.rawValue)
    }
}

private struct ModelRow: View {
    @Environment(\.dynamicTypeSize) private var typeSize
    let title: String
    let detail: String
    let selected: Bool

    var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                SettingsRowLabel(title: title, detail: detail)
                if selected, typeSize.isAccessibilitySize {
                    Text("Selected")
                        .font(.footnote)
                        .foregroundStyle(HexTheme.success)
                        .accessibilityHidden(true)
                }
            }
            .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
            if selected, !typeSize.isAccessibilitySize {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundStyle(HexTheme.success)
                    .accessibilityHidden(true)
            }
            Image(systemName: "chevron.right")
                .font(.subheadline.weight(.medium))
                .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                .foregroundStyle(HexTheme.textMuted)
                .accessibilityHidden(true)
        }
        .multilineTextAlignment(.leading)
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .frame(minHeight: 54)
        .contentShape(Rectangle())
    }
}

@MainActor
extension SpeechModelDestination {
    @ViewBuilder
    func destination(dictation: DictationController) -> some View {
        switch self {
        case .standard: StandardSpeechPage(dictation: dictation)
        case let .gigaAM(model): GigaAMSettingsPage(model: model, dictation: dictation)
        case let .keyboardPack(pack): KeyboardPackPage(dictation: dictation, download: pack.download)
        case .compactUltra:
            if CompactUltraModel.included {
                CompactUltraPage(dictation: dictation, download: .shared)
            }
        }
    }
}

@MainActor
extension KeyboardPack {
    var download: KeyboardPackDownload {
        switch self {
        case .tinyASR: .tiny
        case .rumble: .rumble
        }
    }
}

extension ModelDownloadStatus {
    static func transferLabel(_ progress: Double) -> String {
        if progress >= 1 { return String(localized: "Verifying…") }
        if progress < 0.01 { return String(localized: "Downloading…") }
        let percent = min(0.99, progress).formatted(.percent.precision(.fractionLength(0)))
        return String(localized: "Downloading · \(percent)")
    }

    func menuDetail(available: String) -> String {
        switch self {
        case .available: available
        case .unavailable: String(localized: "Not available on this iPhone")
        case let .downloading(progress): Self.transferLabel(progress)
        case .verifying: String(localized: "Verifying…")
        case .installed: String(localized: "Installed")
        case .incomplete: String(localized: "Download again")
        case .failed: String(localized: "Try again")
        }
    }
}
