import SwiftUI

struct TinyASRRow: View {
    let dictation: DictationController
    var identifier = "dictation.tinyASR"
    private let download = TinyASRDownload.shared
    @State private var open = false

    private var detail: String {
        if download.progress != nil { return String(localized: "Preparing TinyASR Lite…") }
        if download.needsRepair { return String(localized: "Download again") }
        if download.installed {
            if download.paused { return String(localized: "Paused") }
            return download.language?.name ?? String(localized: "Installed · Off")
        }
        return String(localized: "Russian, English and Ukrainian · 35 MB")
    }

    var body: some View {
        Button {
            open = true
        } label: {
            SettingsLinkLabel(
                title: String(localized: "TinyASR Lite (Experimental)"),
                detail: detail,
                icon: "waveform"
            )
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(identifier)
        .accessibilityAddTraits(download.activeLanguage == nil ? [] : .isSelected)
        .navigationDestination(isPresented: $open) {
            TinyASRPage(dictation: dictation, download: download)
        }
    }
}

struct TinyASRPage: View {
    let dictation: DictationController
    let download: TinyASRDownload
    @State private var remove = false
    @Environment(\.scenePhase) private var scene

    private var requirement: String? {
        guard #available(iOS 26.0, *) else {
            return String(localized: "Keyboard dictation requires iOS 26 or later.")
        }
        guard download.installer != nil else {
            return String(localized: "The app and keyboard need a shared App Group.")
        }
        if dictation.englishOnly || LanguageSettings().englishOnly {
            return String(localized: "Turn off English only in Dictation to use TinyASR Lite.")
        }
        if AstraDictation().isEnabled {
            return String(localized: "Turn off remote dictation in Labs to use TinyASR Lite.")
        }
        return nil
    }

    var body: some View {
        SettingsPageScaffold(title: "TinyASR Lite") {
            note("TinyASR Lite recognizes speech on this iPhone in one language at a time.")
            if download.installed || download.language != nil {
                SettingsSectionHeader(title: "Keyboard dictation")
                SettingsCard {
                    choice(nil)
                    if download.installed {
                        ForEach(TinyASRLanguage.allCases, id: \.self) { language in
                            SettingsDivider()
                            choice(language)
                        }
                    }
                }
                if download.installed, download.paused, download.settings.loadGuard.lastLoadWasInterrupted {
                    note("TinyASR Lite paused after a load failure. Select a language again to retry.")
                }
                if dictation.keyboardSessionEnabled {
                    note("End the active mic session in ZvuKey to try TinyASR Lite.")
                }
                note("Off restores your usual keyboard model. The app and active mic sessions keep their own model.")
            }
            SettingsSectionHeader(title: "Model files")
            SettingsCard {
                VStack(alignment: .leading, spacing: 10) {
                    if let requirement {
                        Text(verbatim: requirement)
                            .foregroundStyle(HexTheme.textBase)
                    }
                    if let progress = download.progress {
                        transfer(progress)
                    } else if download.installed {
                        Text("Installed · About 77 MB on this iPhone")
                    } else if download.needsRepair {
                        Text("These files are incomplete. Remove them and download the pack again.")
                    } else if requirement == nil {
                        downloadButtons
                    }
                    if let message = download.message {
                        Text(verbatim: message)
                            .foregroundStyle(HexTheme.textMuted)
                    }
                    if download.hasFiles && download.progress == nil {
                        removeButton
                    }
                }
                .font(.subheadline)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(16)
            }
            SettingsSectionHeader(title: "How to test")
            note("""
                Allow Full Access and microphone access. \
                End the mic session, then dictate in Notes and tap the checkmark.
                """)
            note("Text appears when you finish. Turn on Keyboard diagnostics to see which model ran.")
            note("On the full keyboard, slide your finger from the waveform, then tap Language.")
            note("Try short phrases first. Names and mixed languages can be less accurate.")
            note("After 90 seconds, or if memory runs low, ZvuKey can use Apple Speech if your language is installed.")
        }
        .task(id: scene) {
            if scene == .active { await download.checkFiles() }
        }
    }

    private func choice(_ language: TinyASRLanguage?) -> some View {
        let selected = language == download.language
        return Button {
            download.select(language)
        } label: {
            HStack {
                Text(verbatim: language?.name ?? String(localized: "Off"))
                Spacer()
                if selected {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(HexTheme.success)
                        .accessibilityHidden(true)
                }
            }
            .padding(.horizontal, 16)
            .frame(minHeight: 50)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
        .accessibilityIdentifier("tinyasr.select.\(language?.rawValue ?? "off")")
        .disabled(language != nil && requirement != nil)
    }

    @ViewBuilder private var downloadButtons: some View {
        Text("The pack downloads from Hugging Face and uses about 77 MB after setup. Choose a language to turn it on.")
        Button {
            download.start(cellular: false)
        } label: {
            Text("Download on Wi-Fi (35 MB)")
                .foregroundStyle(HexTheme.textContrast)
                .frame(maxWidth: .infinity, minHeight: 30)
        }
        .buttonStyle(.borderedProminent)
        .controlSize(.large)
        .tint(HexTheme.bgContrast)
        .accessibilityIdentifier("tinyasr.download")
        Button("Use mobile data") { download.start(cellular: true) }
            .frame(minHeight: 44)
            .accessibilityIdentifier("tinyasr.cellular")
    }

    @ViewBuilder private func transfer(_ progress: Double) -> some View {
        if progress < 1 {
            ProgressView(value: progress) { Text("Downloading TinyASR Lite") }
        } else {
            ProgressView("Verifying and preparing TinyASR Lite")
        }
        Button("Cancel") { download.cancel() }
            .frame(minHeight: 44)
            .accessibilityIdentifier("tinyasr.cancel")
    }

    private var removeButton: some View {
        Button("Remove TinyASR Lite", role: .destructive) { remove = true }
            .frame(minHeight: 44)
            .accessibilityIdentifier("tinyasr.remove")
            .confirmationDialog("Remove TinyASR Lite?", isPresented: $remove) {
                Button("Remove TinyASR Lite", role: .destructive) { download.remove() }
            } message: {
                Text("This restores your usual keyboard model and removes the three languages in this pack.")
            }
    }

    private func note(_ text: LocalizedStringKey) -> some View {
        Text(text)
            .font(.subheadline)
            .foregroundStyle(HexTheme.textMuted)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 12)
    }
}
