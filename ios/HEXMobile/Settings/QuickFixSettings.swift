import SwiftUI

struct QuickFixSettingsRow: View {
    @State private var downloads = RussianGrammarDownload.shared
    @State private var isOpen = SettingsSnapshotFixture.scene == "settings-keyboard-quickfix"

    var body: some View {
        Button {
            isOpen = true
        } label: {
            SettingsLinkLabel(
                title: String(localized: "Quick Fix"),
                detail: downloads.installed
                    ? String(localized: "Russian grammar installed")
                    : String(localized: "Russian spelling and optional grammar"),
                icon: "text.badge.checkmark"
            )
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("keyboard.quickFix")
        .navigationDestination(isPresented: $isOpen) { QuickFixSettings(downloads: downloads) }
    }
}

struct QuickFixSettings: View {
    let downloads: RussianGrammarDownload
    @Environment(\.horizontalSizeClass) private var sizeClass
    @State private var confirmDownload = false
    @State private var confirmRemoval = false
    @State private var practice = ""
    @FocusState private var editing: Bool

    var body: some View {
        SettingsPageScaffold(title: "Quick Fix") {
            note("""
                Select a word or put the cursor at the end of a sentence. Tap Quick Fix to review the suggestion. \
                Only Apply changes your text.
                """)
            SettingsCard {
                VStack(alignment: .leading, spacing: 10) {
                    Label("Russian grammar", systemImage: "text.badge.checkmark").font(.headline)
                    note("""
                        Proofbird checks agreement and word endings in complete sentences on your iPhone. \
                        Russian spelling and basic checks work without a download.
                        """)
                    controls
                    if let message = downloads.message {
                        Text(message)
                            .font(.subheadline)
                            .accessibilityIdentifier("grammar.error")
                    }
                }
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            if downloads.available {
                note("The app downloads the pack from GitHub. Your text stays on this iPhone.")
            }
            SettingsSectionHeader(title: "Try Quick Fix")
            note("Choose an example. Switch to the ZvuKey keyboard and tap Quick Fix.")
            SettingsCard {
                example("малако")
                SettingsDivider()
                example("Она пришел домой.")
                if downloads.installed {
                    SettingsDivider()
                    example("Дети играет в парке.")
                    SettingsDivider()
                    example("Я купил красивая машина.")
                }
            }
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            practiceBar
        }
        .foregroundStyle(HexTheme.textBase)
        .onAppear { downloads.refresh() }
        .confirmationDialog("Download Russian grammar?", isPresented: $confirmDownload, titleVisibility: .visible) {
            Button("Wi-Fi only") { downloads.start(cellular: false) }
            Button("Allow mobile data") { downloads.start(cellular: true) }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("102 MB download from GitHub. The installed pack uses 160 MB.")
        }
        .confirmationDialog("Remove Russian grammar?", isPresented: $confirmRemoval, titleVisibility: .visible) {
            Button("Remove", role: .destructive) { downloads.remove() }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Spelling and basic checks will still work.")
        }
    }

    // Installing the pack inserts more examples. Keep the editor independent of their scroll position.
    private var practiceBar: some View {
        HStack(spacing: 8) {
            TextField("Test keyboard…", text: $practice, axis: .vertical)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .focused($editing)
                .lineLimit(1...4)
                .padding(16)
                .background(HexTheme.layer02, in: RoundedRectangle(cornerRadius: HexTheme.cardRadius))
                .accessibilityIdentifier("grammar.practice")
            if editing {
                Button {
                    editing = false
                } label: {
                    Label("Done", systemImage: "keyboard.chevron.compact.down")
                        .labelStyle(.iconOnly)
                        .frame(minWidth: 44, minHeight: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("grammar.done")
            }
        }
        .frame(maxWidth: HexLayout.column(for: sizeClass))
        .padding(.horizontal, HexTheme.pageMargin)
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity)
        .background(HexTheme.bgDeep)
    }

    @ViewBuilder private var controls: some View {
        if !downloads.available {
            note("This installation can’t share a grammar pack with the keyboard.")
        } else if let progress = downloads.progress {
            ProgressView(value: progress)
                .accessibilityLabel("Russian grammar")
            HStack {
                if progress == 1 {
                    Text("Verifying grammar pack…")
                } else {
                    Text(progress, format: .percent.precision(.fractionLength(0)))
                }
                Spacer(minLength: 8)
                Button("Cancel", action: downloads.cancel).frame(minHeight: 44)
            }
        } else if downloads.hasFiles {
            if downloads.installed {
                Label("Installed · 160 MB", systemImage: "checkmark.circle.fill")
                    .foregroundStyle(HexTheme.success)
            } else {
                note("This pack is incomplete. Remove it and download it again.")
            }
            Button(role: .destructive) {
                confirmRemoval = true
            } label: {
                Text("Remove").foregroundStyle(HexTheme.danger).frame(minHeight: 44)
            }
            .accessibilityIdentifier("grammar.remove")
        } else {
            Button {
                confirmDownload = true
            } label: {
                Text("Download · 102 MB").foregroundStyle(HexTheme.textContrast)
            }
            .buttonStyle(.borderedProminent)
            .tint(HexTheme.bgContrast)
            .controlSize(.large)
            .accessibilityIdentifier("grammar.download")
        }
    }

    private func example(_ text: String) -> some View {
        Button {
            practice = text
            editing = true
        } label: {
            HStack {
                Text(verbatim: text)
                    .multilineTextAlignment(.leading)
                Spacer(minLength: 12)
                Image(systemName: "pencil")
                    .foregroundStyle(HexTheme.textMuted)
                    .accessibilityHidden(true)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .frame(minHeight: 48)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityHint("Puts this example in the practice field.")
    }

    private func note(_ text: LocalizedStringKey) -> some View {
        Text(text)
            .font(.subheadline)
            .foregroundStyle(HexTheme.textMuted)
            .fixedSize(horizontal: false, vertical: true)
    }
}
