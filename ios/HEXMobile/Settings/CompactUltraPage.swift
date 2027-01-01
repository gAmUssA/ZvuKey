import SwiftUI

@MainActor @Observable
final class CompactUltraDownload {
    static let shared = CompactUltraDownload()

    @ObservationIgnored private var task: Task<Void, Never>?
    @ObservationIgnored private var generation = UUID()
    private(set) var progress: Double?
    private(set) var message: String?
    private(set) var installed = false
    private(set) var hasFiles = false
    private(set) var enabled = false
    private let installer: CompactUltraInstaller
    private let settings: CompactUltraSettings

    init(installer: CompactUltraInstaller = .init(), settings: CompactUltraSettings = .init()) {
        self.installer = installer
        self.settings = settings
        refresh()
    }

    func refresh() {
        installed = CompactUltraModel.installedEncoder(in: installer.root) != nil
        hasFiles = [installer.target, installer.staging].contains { FileManager.default.fileExists(atPath: $0.path) }
        enabled = settings.isEnabled
    }

    func setEnabled(_ value: Bool) {
        guard !value || (installed && task == nil) else { return }
        settings.isEnabled = value
        refresh()
    }

    func start(cellular: Bool) {
        guard task == nil, !installed else { return }
        setEnabled(false)
        message = nil
        progress = 0
        let id = UUID()
        generation = id
        task = Task { [self] in
            defer {
                progress = nil
                task = nil
                refresh()
            }
            do {
                try await installer.download(cellular: cellular) { [weak self] fraction in
                    Task { @MainActor in
                        guard let self, self.generation == id, let current = self.progress else { return }
                        self.progress = max(current, fraction)
                    }
                }
            } catch {
                guard !Task.isCancelled else { return }
                switch error {
                case CompactUltraInstaller.Failure.space, CocoaError.fileWriteOutOfSpace:
                    message = String(localized: "Free up 2 GB and try again.")
                case CompactUltraInstaller.Failure.integrity, is CleanupV3Archive.ArchiveError:
                    message = String(localized: "The encoder failed verification. Download it again.")
                case is URLError:
                    message = ModelDownload.networkMessage(for: error, cellular: cellular)
                        ?? String(localized: "Download interrupted. Check your connection and try again.")
                default:
                    message = String(localized:
                        "This iPhone couldn’t prepare Compact Ultra. Standard dictation is unchanged.")
                }
            }
        }
    }

    func cancel() {
        task?.cancel()
    }

    func remove() {
        guard task == nil else { return }
        setEnabled(false)
        message = nil
        do {
            try installer.remove()
        } catch {
            message = String(localized: "Couldn’t remove Compact Ultra. Try again.")
        }
        refresh()
    }
}

struct CompactUltraRow: View {
    let dictation: DictationController
    private let download = CompactUltraDownload.shared
    @State private var open = SettingsSnapshotFixture.scene?.hasPrefix("settings-dictation-compact") == true

    var body: some View {
        SettingsCard {
            Button {
                open = true
            } label: {
                SettingsLinkLabel(
                    title: "Compact Ultra",
                    detail: download.enabled ? String(localized: "Experiment on") : String(localized: "Experimental"),
                    icon: "waveform"
                )
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("dictation.compactUltra")
        }
        .navigationDestination(isPresented: $open) {
            CompactUltraPage(dictation: dictation, download: download)
        }
    }
}

struct CompactUltraPage: View {
    let dictation: DictationController
    let download: CompactUltraDownload
    @State private var confirmRemoval = false
    @Environment(\.scenePhase) private var scenePhase

    private var requirement: String? {
        guard #available(iOS 26.0, *), KeyboardParakeetSettings.fits() else {
            return String(localized: "Requires iOS 26 or later and an iPhone with at least 6 GB of RAM.")
        }
        let group = KeyboardBridge.appGroup
        guard FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: group) != nil else {
            return String(localized: "The app and keyboard need a shared App Group.")
        }
        if dictation.speechDeferred { return String(localized: "Finish speech setup in Dictation first.") }
        if dictation.englishOnly || LanguageSettings().englishOnly {
            return String(localized: "Turn off English only in Dictation.")
        }
        if dictation.engine.isGigaAM || LanguageSettings().gigaAMChoice() != nil {
            return String(localized: "In Dictation → Russian and English, choose Standard speech models.")
        }
        if CohereNanoSettings().isEnabled || TwoLanguageDictationSettings().isEnabled || AstraDictation().isEnabled {
            return String(localized:
                "Compact Ultra can’t run alongside two-language dictation, Cohere or remote dictation.")
        }
        if !KeyboardParakeetSettings().isOn || SpeechModelChoice.current != .multilingual {
            return String(localized: "In Dictation, turn on Speech model in keyboard and choose Parakeet Ultra.")
        }
        guard MultilingualParakeetSettings().language() != nil else {
            return String(localized: "Choose a language supported by Parakeet Ultra, such as Russian or English.")
        }
        guard SpeechModelStore.isComplete(SpeechModelStore.parakeetUltra) else {
            return String(localized: "Wait for the regular Parakeet Ultra download to finish in Dictation.")
        }
        return nil
    }

    var body: some View {
        SettingsPageScaffold(title: "Compact Ultra") {
            note("""
            Compact Ultra splits speech into overlapping five-second windows to fit a smaller \
            keyboard memory limit.
            """)
            SettingsCard {
                if download.installed {
                    Toggle(isOn: Binding(get: { download.enabled }, set: download.setEnabled)) {
                        Text("Use Compact Ultra")
                            .foregroundStyle(HexTheme.textBase)
                            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                            .contentShape(Rectangle())
                            .onTapGesture { download.setEnabled(!download.enabled) }
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 6)
                    .tint(HexTheme.success)
                    .disabled(!download.enabled && requirement != nil)
                    .accessibilityIdentifier("compact.enable")
                    SettingsDivider()
                }
                VStack(alignment: .leading, spacing: 10) {
                    TimelineView(.periodic(from: .now, by: 2)) { _ in
                        controls
                    }
                    if let message = download.message { detail(Text(verbatim: message)) }
                    if download.hasFiles, download.progress == nil {
                        Button("Remove encoder", role: .destructive) { confirmRemoval = true }
                            .frame(minHeight: 44)
                            .accessibilityIdentifier("compact.remove")
                            .confirmationDialog("Remove Compact Ultra?", isPresented: $confirmRemoval) {
                                Button("Remove encoder", role: .destructive) { download.remove() }
                            } message: {
                                Text("This turns off the experiment and keeps the regular Parakeet Ultra model.")
                            }
                    }
                }
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            SettingsSectionHeader(title: "How to test")
            note("""
            Allow Full Access, microphone and speech recognition. End any active mic session in \
            ZvuKey, then dictate in another app.
            """)
            note("""
            After you stop, look for Compact Ultra above the keys. Apple Speech means the keyboard \
            used its fallback.
            """)
            SettingsSectionHeader(title: "Limits")
            note("""
            No live words. The first result can take several seconds. Check for missed or repeated \
            words, especially when switching languages.
            """)
            note("""
            Apple Speech can take over after 90 seconds, when memory is low or if the Neural Engine \
            is unavailable. The keyboard may restart or ask you to open ZvuKey.
            """)
        }
        .onAppear { download.refresh() }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { download.refresh() }
        }
    }

    @ViewBuilder private var controls: some View {
        if let progress = download.progress {
            ModelTransferProgress(
                name: "Compact Ultra", bytes: CompactUltraInstaller.archive.bytes,
                status: ModelDownloadStatus(progress: progress, installed: false),
                cancelIdentifier: "compact.cancel", cancel: download.cancel
            )
        } else if let requirement {
            detail(Text(verbatim: requirement))
        } else if download.installed {
            if download.enabled {
                if dictation.keyboardSessionEnabled {
                    note("End the active microphone session in ZvuKey to test the keyboard.")
                } else {
                    note("The keyboard will try Compact Ultra after you stop speaking, even where regular Ultra fits.")
                }
                if let limit = KeyboardParakeetSettings().keyboardLimit, limit > 0 {
                    Text("Keyboard memory limit of \(limit / 1_048_576) MiB")
                        .font(.footnote.monospacedDigit())
                        .foregroundStyle(HexTheme.textMuted)
                }
            } else {
                note("The encoder is installed. Turn on the switch to try it.")
            }
        } else {
            note("""
            Keep Parakeet Ultra (632 MB). The extra encoder downloads from GitHub. Leave 2 GB free \
            for setup and keep ZvuKey open.
            """)
            Button { download.start(cellular: false) } label: {
                Text("Download on Wi-Fi (605 MB)")
                    .foregroundStyle(HexTheme.textContrast)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .tint(HexTheme.bgContrast)
            .controlSize(.large)
            .accessibilityIdentifier("compact.download")
            Button("Use mobile data") { download.start(cellular: true) }
                .frame(minHeight: 44)
                .accessibilityIdentifier("compact.cellular")
        }
    }

    private func note(_ text: LocalizedStringKey) -> some View {
        detail(Text(text))
    }

    private func detail(_ text: Text) -> some View {
        text
            .font(.subheadline)
            .foregroundStyle(HexTheme.textBase)
            .fixedSize(horizontal: false, vertical: true)
    }
}
