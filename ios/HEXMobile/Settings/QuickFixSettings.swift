import SwiftUI

struct QuickFixSettingsRow: View {
    @State private var downloads = RussianDownloads.grammar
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
    @State private var practice = ""
    @FocusState private var editing: Bool

    var body: some View {
        SettingsPageScaffold(title: "Quick Fix") {
            SettingsNote("""
                Select text or put the cursor at the end of your message. Tap Quick Fix to review it. \
                Only Apply changes your text.
                """)
            SettingsCard {
                VStack(alignment: .leading, spacing: 10) {
                    Label("Russian grammar", systemImage: "text.badge.checkmark").font(.headline)
                    SettingsNote("""
                        Proofbird checks agreement and word endings on your iPhone. \
                        You can start in lowercase and leave off the final period. \
                        Spelling and basic checks work without a download.
                        """)
                    RussianPackControls(downloads: downloads)
                }
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            if downloads.available {
                SettingsNote("The app downloads the pack from GitHub. Your text stays on this iPhone.")
            }
            SettingsSectionHeader(title: "Try Quick Fix")
            SettingsNote("Choose an example. Switch to the ZvuKey keyboard and tap Quick Fix.")
            SettingsCard {
                example("малако")
                SettingsDivider()
                example("Она пришел домой.")
                SettingsDivider()
                example("Мне нужно три билет.")
                SettingsDivider()
                example("Я надеюсь что мы успеем.")
                SettingsDivider()
                example("Дети играет в парк")
                SettingsDivider()
                example("письмо была отправлена вчера")
                SettingsDivider()
                example("Мы говорили о новый проект.")
                SettingsDivider()
                example("Я купил красивая машина.")
                SettingsDivider()
                example("Когда закончишь напиши в Slack")
                if downloads.installed {
                    SettingsDivider()
                    example("мама купил хлеб")
                    SettingsDivider()
                    example("я уже проверил новая версия")
                }
            }
            SettingsSectionHeader(title: "Try Fix Layout")
            SettingsNote("""
                Tap Quick Fix, then Fix Layout. Choose the version you meant to type. Only Apply changes your text.
                """)
            SettingsCard {
                example("Ghbdtn")
                SettingsDivider()
                example("руддщ")
                SettingsDivider()
                example("Privet")
                SettingsDivider()
                example("Priwet")
            }
            SettingsSectionHeader(title: "Try Rewrite")
            SettingsNote("""
                After Quick Fix, tap Rewrite to shorten the original. Compare both versions before tapping Apply.
                """)
            SettingsCard {
                example("В данный момент я проверяю GitHub.")
                SettingsDivider()
                example("We need the file in order to start.")
                SettingsDivider()
                example("В настоящий момент я занят.")
            }
            SettingsNote("""
                Rewrite uses Apple’s on-device model when available. Built-in phrases work offline, \
                including in messages with both English and Russian.
                """)
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            practiceBar
        }
        .foregroundStyle(HexTheme.textBase)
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
}
