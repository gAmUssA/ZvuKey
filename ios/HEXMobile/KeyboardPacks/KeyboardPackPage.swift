import SwiftUI

struct KeyboardPackRow: View {
    let dictation: DictationController
    let download: KeyboardPackDownload
    let identifier: String
    @State private var open = false

    private var detail: String {
        if download.progress != nil { return String(localized: "Preparing \(download.name)…") }
        if download.needsRepair { return String(localized: "Download again") }
        if download.installed {
            if download.paused { return String(localized: "Paused") }
            return download.language?.name ?? String(localized: "Installed · Off")
        }
        switch download.settings.model {
        case .tinyASR: return String(localized: "Russian, English and Ukrainian · 35 MB")
        case .rumble: return String(localized: "Russian or English · 8 seconds · 440 MB")
        }
    }

    var body: some View {
        Button {
            open = true
        } label: {
            SettingsLinkLabel(
                title: String(localized: "\(download.name) (Experimental)"),
                detail: detail,
                icon: "waveform"
            )
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(identifier)
        .accessibilityAddTraits(download.activeLanguage == nil ? [] : .isSelected)
        .navigationDestination(isPresented: $open) {
            KeyboardPackPage(dictation: dictation, download: download)
        }
    }
}

struct KeyboardPackPage: View {
    let dictation: DictationController
    let download: KeyboardPackDownload
    @State private var remove = false
    @Environment(\.scenePhase) private var scene

    private var rumble: Bool { download.settings.model == .rumble }
    private var identifier: String { rumble ? "rumble" : "tinyasr" }

    private var requirement: String? {
        guard #available(iOS 26.0, *) else {
            return String(localized: "Keyboard dictation requires iOS 26 or later.")
        }
        guard download.installer != nil else {
            return String(localized: "The app and keyboard need a shared App Group.")
        }
        if dictation.englishOnly || LanguageSettings().englishOnly {
            return String(localized: "Turn off English only in Dictation to use \(download.name).")
        }
        if AstraDictation().isEnabled {
            return String(localized: "Turn off remote dictation in Labs to use \(download.name).")
        }
        return nil
    }

    var body: some View {
        SettingsPageScaffold(title: rumble ? "Rumble 2 Flash" : "TinyASR Lite") {
            if rumble {
                note("Choose Russian or English, then dictate up to 8 seconds in that language.")
                note("This experiment needs extra memory. On some iPhones the keyboard may close during recognition.")
            } else {
                note("TinyASR Lite recognizes speech on this iPhone in one language at a time.")
            }
            if download.installed || download.language != nil {
                SettingsSectionHeader(title: "Keyboard dictation")
                SettingsCard {
                    choice(nil)
                    if download.installed {
                        ForEach(download.settings.model.languages, id: \.self) { language in
                            SettingsDivider()
                            choice(language)
                        }
                    }
                }
                if download.installed, download.paused, download.settings.loadGuard.lastLoadWasInterrupted {
                    note("\(download.name) paused after a load failure. Select a language again to retry.")
                }
                if download.installed {
                    if dictation.keyboardSessionEnabled {
                        note("End the active mic session in ZvuKey to try \(download.name).")
                    }
                    note("Choosing a language switches off the other experimental keyboard model.")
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
                        if rumble {
                            Text("Installed · About 470 MB on this iPhone")
                        } else {
                            Text("Installed · About 77 MB on this iPhone")
                        }
                    } else if download.needsRepair {
                        Text("These files are incomplete. Remove them and download the pack again.")
                    } else if requirement == nil {
                        downloadButtons
                    }
                    if let message = download.message {
                        Text(verbatim: message)
                            .foregroundStyle(HexTheme.textMuted)
                    }
                    if download.hasFiles, download.progress == nil {
                        removeButton
                    }
                }
                .font(.subheadline)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(16)
            }
            SettingsSectionHeader(title: "How to test")
            note(
                """
                Allow Full Access and microphone access. \
                End the mic session, then dictate in Notes and tap the checkmark.
                """)
            note("Text appears when you finish. Turn on Keyboard diagnostics to see which model ran.")
            note("On the full keyboard, slide your finger from the waveform, then tap Language.")
            note("Try short phrases first. Names and mixed languages can be less accurate.")
            if rumble {
                note(
                    """
                    Over 8 seconds or low on memory? ZvuKey tries the full recording with Apple Speech on this iPhone. \
                    If the language isn’t installed, try a shorter phrase.
                    """)
            } else {
                note(
                    """
                    After 90 seconds, or if memory runs low, ZvuKey can use Apple Speech if your language is installed.
                    """)
            }
        }
        .task(id: scene) {
            if scene == .active { await download.checkFiles() }
        }
    }

    private func choice(_ language: KeyboardPackLanguage?) -> some View {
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
        .accessibilityIdentifier("\(identifier).select.\(language?.rawValue ?? "off")")
        .disabled(language != nil && requirement != nil)
    }

    @ViewBuilder private var downloadButtons: some View {
        if rumble {
            Text(
                """
                The pack downloads from Hugging Face. Allow 1.5 GB for setup. It uses about 470 MB afterward. \
                Choose a language to turn it on.
                """)
        } else {
            Text(
                """
                The pack downloads from Hugging Face and uses about 77 MB after setup. Choose a language to turn it on.
                """)
        }
        Button {
            download.start(cellular: false)
        } label: {
            Group {
                if rumble { Text("Download on Wi-Fi (440 MB)") } else { Text("Download on Wi-Fi (35 MB)") }
            }
            .foregroundStyle(HexTheme.textContrast)
            .frame(maxWidth: .infinity, minHeight: 30)
        }
        .buttonStyle(.borderedProminent)
        .controlSize(.large)
        .tint(HexTheme.bgContrast)
        .accessibilityIdentifier("\(identifier).download")
        Button("Use mobile data") { download.start(cellular: true) }
            .frame(minHeight: 44)
            .accessibilityIdentifier("\(identifier).cellular")
    }

    @ViewBuilder private func transfer(_ progress: Double) -> some View {
        if progress < 1 {
            ProgressView(value: progress) { Text("Downloading \(download.name)") }
        } else {
            ProgressView("Verifying and preparing \(download.name)")
        }
        Button("Cancel") { download.cancel() }
            .frame(minHeight: 44)
            .accessibilityIdentifier("\(identifier).cancel")
    }

    private var removeButton: some View {
        Button("Remove \(download.name)", role: .destructive) { remove = true }
            .frame(minHeight: 44)
            .accessibilityIdentifier("\(identifier).remove")
            .confirmationDialog("Remove \(download.name)?", isPresented: $remove) {
                Button("Remove \(download.name)", role: .destructive) { download.remove() }
            } message: {
                Text("This removes the pack from this iPhone. If it’s selected, your usual keyboard model takes over.")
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
