import SwiftUI

struct GigaAMSettingsPage: View {
    let model: GigaAMModel
    let dictation: DictationController
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.scenePhase) private var scenePhase
    @State private var downloads = GigaAMDownloads.shared
    @State private var removing: GigaAMModel?

    private var activity: SpeechModelActivity {
        dictation.speechModelActivity(verifyingCopy: downloads.preparingKeyboard)
    }

    private var canManageKeyboardCopy: Bool {
        guard #available(iOS 26.0, *), model == .developer, downloads.canShareDev else { return false }
        return downloads.installed.contains(.developer) || downloads.keyboardDevEnabled
    }

    private var message: String? {
        if let failed = downloads.failedDownload, failed != model { return dictation.gigaAMNotice }
        return downloads.errorMessage ?? dictation.gigaAMNotice
    }

    var body: some View {
        SettingsPageScaffold(title: LocalizedStringKey(model.name)) {
            SpeechModelStatusCard(activity: activity) { dictation.prepareModel() }
            if dictation.englishOnly {
                note("Choosing a model turns off English only.")
            }
            if let pack = KeyboardPackDownload.activeChoice {
                note("""
                This changes the app and active mic sessions. \
                Turn off \(pack.model.recognizer.name) to use this choice in the keyboard.
                """)
            }
            if AstraDictation().isEnabled {
                note("Remote dictation is on. Turn it off in Labs to keep all recordings on this iPhone.")
            }
            if let current = downloads.downloading, current != model, !downloads.installed.contains(model) {
                note("Finish or cancel the \(current.name) download first.")
            }
            modelCard(model)
            if let message {
                Text(message)
                    .font(.subheadline)
                    .foregroundStyle(HexTheme.textBase)
                    .padding(.horizontal, 12)
            }
            note("GigaAM can recognize Russian and English in one sentence. Other languages use the standard models.")
            if canManageKeyboardCopy { keyboardDev }
            SettingsSectionHeader(title: "From the keyboard")
            let route = KeyboardSpeechRoute.snapshot(devCopyReady: downloads.keyboardDevEnabled)
            Text(route.detail(for: model, canShareDev: downloads.canShareDev))
                .font(.subheadline)
                .foregroundStyle(HexTheme.textBase)
                .padding(.horizontal, 12)
            note("For back-to-back recordings, open Dictation → Microphone and choose Keep mic warm.")
            note("GigaAM downloads come from Hugging Face. Switch models before removing the selected one.")
        }
        .onChange(of: scenePhase, initial: true) {
            if scenePhase == .active, SettingsSnapshotFixture.gigaAMState == nil { downloads.refresh() }
        }
        .onChange(of: message) { _, message in
            if let message { AccessibilityNotification.Announcement(message).post() }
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
                Text("Russian and English").font(.headline)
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
                    selectionMark.accessibilityHidden(true)
                    Text("Selected")
                        .foregroundStyle(HexTheme.success)
                        .accessibilityAddTraits(.isSelected)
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
                SpeechPackDownloadButtons(
                    name: model.name, size: size, identifier: model.rawValue,
                    retry: downloads.status(for: model) == .failed
                ) { cellular in
                    downloads.start(model, cellular: cellular)
                }
                .disabled(downloads.downloading != nil || downloads.preparingKeyboard)
            }
        }
        .frame(minHeight: 44)
        .disabled(!activity.allowsSelection)
    }
}
