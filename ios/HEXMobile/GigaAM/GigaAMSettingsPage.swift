import SwiftUI

struct GigaAMSettingsRow: View {
    let dictation: DictationController
    @Binding var isOpen: Bool

    var body: some View {
        Button {
            isOpen = true
        } label: {
            HStack(spacing: 12) {
                SettingsRowLabel(
                    title: String(localized: "Russian and English"),
                    detail: dictation.englishOnly
                        ? String(localized: "Paused while English only is on")
                        : dictation.selectedGigaAM?.name ?? String(localized: "Optional GigaAM models for mixed speech")
                )
                Spacer(minLength: 8)
                Image(systemName: "chevron.right")
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(HexTheme.textMuted)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .frame(minHeight: 50)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("gigaam-settings")
        .navigationDestination(isPresented: $isOpen) {
            GigaAMSettingsPage(dictation: dictation)
        }
    }
}

private struct GigaAMSettingsPage: View {
    let dictation: DictationController
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.scenePhase) private var scenePhase
    @State private var downloads = GigaAMDownloads.shared
    @State private var removing: GigaAMModel?
    @State private var requesting: GigaAMModel?

    private var activity: SpeechModelActivity {
        dictation.speechModelActivity(verifyingCopy: downloads.preparingKeyboard)
    }

    private var groups: [ModelDownloadGroup] {
        var entries: [(ModelDownloadGroup.Item, ModelDownloadStatus)] = GigaAMModel.allCases.map {
            (.speech($0), downloads.status(for: $0))
        }
        entries.append((.grammar, RussianDownloads.grammar.status))
        entries.append((.punctuation, RussianDownloads.punctuation.status))
        return ModelDownloadGroup.sections(entries)
    }

    private var usesStandardModels: Bool { !dictation.englishOnly && dictation.selectedGigaAM == nil }

    var body: some View {
        SettingsPageScaffold(title: "Russian and English") {
            SpeechModelStatusCard(activity: activity) { dictation.prepareModel() }
            ModelFilesCard(downloads: downloads)
            note("""
                GigaAM recognizes both languages in the same sentence. Download a model, then choose Use. \
                Other languages keep their usual models.
                """)
            if let pack = KeyboardPackDownload.activeChoice {
                note("""
                This changes the app and active mic sessions. \
                Turn off \(pack.model.recognizer.name) to use this choice in the keyboard.
                """)
            }
            if AstraDictation().isEnabled {
                note("Remote dictation is on. Turn it off in Labs to keep all recordings on this iPhone.")
            }
            if dictation.englishOnly {
                note("English only is on. Turn it off in Dictation to resume your saved model.")
            }
            SettingsCard {
                Button { dictation.selectGigaAM(nil) } label: {
                    HStack {
                        SettingsRowLabel(
                            title: String(localized: "Standard speech models"),
                            detail: KeyboardParakeetSettings.fits() ? String(localized: """
                                Choose this option, then go to Dictation → Model → Parakeet Ultra.
                                """) : nil
                        )
                        Spacer()
                        if usesStandardModels { selectionMark }
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    .frame(minHeight: 52)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .disabled(!activity.allowsSelection)
                .accessibilityAddTraits(usesStandardModels ? .isSelected : [])
            }
            if let message = downloads.errorMessage ?? dictation.gigaAMNotice {
                Text(message)
                    .font(.subheadline)
                    .foregroundStyle(HexTheme.textBase)
                    .padding(.horizontal, 12)
            }
            ForEach(groups) { group in
                SettingsSectionHeader(title: group.title)
                    .accessibilityAddTraits(.isHeader)
                if group.id == .available, !group.transferring {
                    note("Tap Download to choose Wi-Fi or mobile data.")
                }
                ForEach(group.items, id: \.self) { item in
                    switch item {
                    case let .speech(model):
                        modelCard(model)
                        if model == .developer, #available(iOS 26.0, *), downloads.canShareDev,
                           downloads.installed.contains(.developer) || downloads.keyboardDevEnabled {
                            keyboardDev
                        }
                    case .grammar:
                        reviewPack(RussianDownloads.grammar)
                    case .punctuation:
                        reviewPack(RussianDownloads.punctuation)
                    }
                }
            }
            SettingsSectionHeader(title: "From the keyboard")
            if downloads.keyboardDevEnabled, dictation.selectedGigaAM == .developer {
                note("""
                    If memory is low or the keyboard can’t record, open ZvuKey when prompted. \
                    A warm mic session still uses the app.
                    """)
            } else {
                note("""
                    With Full Access on, tap the dictation key and open ZvuKey when prompted. \
                    Return to your text field to finish. For back-to-back recordings, choose Keep mic warm in Dictation.
                    """)
            }
            note("GigaAM downloads come from Hugging Face. Switch models before removing the selected one.")
        }
        .onChange(of: scenePhase, initial: true) {
            if scenePhase == .active, SettingsSnapshotFixture.gigaAMState == nil { downloads.refresh() }
        }
        .onChange(of: downloads.errorMessage ?? dictation.gigaAMNotice) { _, message in
            if let message { AccessibilityNotification.Announcement(message).post() }
        }
        .confirmationDialog(
            "Download GigaAM?",
            isPresented: Binding(get: { requesting != nil }, set: { if !$0 { requesting = nil } }),
            titleVisibility: .visible,
            presenting: requesting
        ) { model in
            Button("Wi-Fi only") { downloads.start(model, cellular: false) }
            Button("Allow mobile data") { downloads.start(model, cellular: true) }
            Button("Cancel", role: .cancel) {}
        } message: { model in
            Text("\(model.name) · \(KeyboardParakeetDownload.format(model.artifact.bytes))")
        }
        .confirmationDialog(
            "Remove this model from your iPhone?",
            isPresented: Binding(get: { removing != nil }, set: { if !$0 { removing = nil } }),
            titleVisibility: .visible,
            presenting: removing
        ) { model in
            Button("Remove", role: .destructive) { downloads.remove(model) }
            Button("Cancel", role: .cancel) {}
        } message: { model in
            if model == .developer, downloads.canShareDev {
                Text("Removing GigaAM Dev also removes any keyboard copy.")
            } else {
                Text(model.name)
            }
        }
    }

    private func reviewPack<Installer: RussianPackInstaller>(_ pack: RussianPackDownload<Installer>) -> some View {
        SettingsCard {
            VStack(alignment: .leading, spacing: 8) {
                Text(pack.kind.name).font(.headline)
                Text(pack.kind == .grammar
                    ? "Quick Fix checks agreement and word endings with Proofbird."
                    : "Dictation review finds more missing punctuation with RUPunct.")
                    .font(.subheadline)
                    .foregroundStyle(HexTheme.textMuted)
                RussianPackControls(downloads: pack)
            }
            .padding(.horizontal, 16)
            .padding(.top, 16)
            .padding(.bottom, 6)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private var selectionMark: some View {
        Image(systemName: "checkmark.circle.fill").foregroundStyle(HexTheme.success)
    }

    @ViewBuilder
    private var keyboardDev: some View {
        SettingsCard {
            Toggle(isOn: Binding(
                get: { downloads.keyboardDevEnabled },
                set: { enabled in Task { await downloads.setKeyboardDev(enabled) } }
            )) {
                Text("GigaAM Dev in keyboard (experimental)")
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .accessibilityIdentifier("keyboard-gigaam-dev")
            .tint(HexTheme.success)
            .disabled(!activity.allowsRemoval || downloads.downloading != nil)
        }
        note("""
            Select GigaAM Dev and enable Full Access to dictate without leaving your text field. \
            Text appears after Stop. Turn this off to remove the 255 MB keyboard copy and keep the app model.
            """)
    }

    private func note(_ text: LocalizedStringKey) -> some View {
        Text(text)
            .font(.subheadline)
            .foregroundStyle(HexTheme.textMuted)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, 12)
    }
}

private extension GigaAMSettingsPage {
    func modelCard(_ model: GigaAMModel) -> some View {
        let selected = !dictation.englishOnly && dictation.selectedGigaAM == model
            && downloads.installed.contains(model)
        let size = KeyboardParakeetDownload.format(model.artifact.bytes)
        return SettingsCard {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text(model.name).font(.headline)
                    Spacer()
                    if selected { selectionMark }
                }
                .accessibilityElement(children: .combine)
                .accessibilityAddTraits(selected ? .isSelected : [])
                Text(model == .multilingual
                    ? String(localized: "Try this when you switch between Russian and English for a whole phrase.")
                    : String(localized: "A smaller model for Russian speech with English programming terms."))
                    .font(.subheadline)
                    .foregroundStyle(HexTheme.textMuted)
                    .fixedSize(horizontal: false, vertical: true)
                if downloads.downloading == model {
                    ModelTransferProgress(
                        name: model.name, bytes: model.artifact.bytes, status: downloads.status(for: model),
                        cancelIdentifier: model.rawValue + ".cancel", cancel: downloads.cancel
                    )
                } else {
                    controls(for: model, selected: selected, size: size)
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 16)
            .padding(.bottom, 6)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    func useButton(_ model: GigaAMModel) -> some View {
        Button { dictation.selectGigaAM(model) } label: {
            Text("Use").foregroundStyle(HexTheme.textContrast).lineLimit(1).fixedSize().frame(minWidth: 44)
        }
        .accessibilityLabel(Text("Use \(model.name)"))
        .accessibilityIdentifier(model.rawValue + ".use")
        .buttonStyle(.borderedProminent)
        .tint(HexTheme.bgContrast)
        .controlSize(.large)
    }

    func controls(for model: GigaAMModel, selected: Bool, size: String) -> some View {
        let stacked = dynamicTypeSize.isAccessibilitySize
        let layout = stacked
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
            : AnyLayout(HStackLayout(spacing: 14))
        return layout {
            if downloads.installed.contains(model) {
                Text(size)
                    .foregroundStyle(HexTheme.textMuted)
                    .accessibilityLabel("Size")
                    .accessibilityValue(Text(size))
                if !stacked { Spacer() }
                if selected {
                    Text("Selected").foregroundStyle(HexTheme.success)
                } else if dictation.selectedGigaAM == model {
                    useButton(model)
                } else {
                    Button(role: .destructive) { removing = model } label: {
                        Text("Remove").frame(minHeight: 44).contentShape(Rectangle())
                    }
                    .accessibilityLabel(Text("Remove \(model.name)"))
                    .disabled(!activity.allowsRemoval)
                    useButton(model)
                }
            } else {
                ModelDownloadButton(name: model.name, size: size, retry: downloads.status(for: model) == .failed) {
                    requesting = model
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityIdentifier(model.rawValue + ".download")
                .disabled(downloads.downloading != nil)
            }
        }
        .frame(minHeight: 44)
        .disabled(!activity.allowsSelection)
    }
}
