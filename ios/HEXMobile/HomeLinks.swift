import SwiftUI

enum HomeSheet: Identifiable {
    case stats
    case acknowledgements
    case practice(KeyboardPractice)
    case report
    case news(WhatsNewRelease)

    var id: String {
        switch self {
        case .stats: "stats"
        case .acknowledgements: "acknowledgements"
        case .practice: "practice"
        case .report: "report"
        case .news(let release): release.id
        }
    }
}

struct HomeLinks: View {
    @Environment(\.openURL) private var openURL
    @Binding var homeSheet: HomeSheet?
    let dictation: DictationController
    let showWhatsNew: (WhatsNewRelease) -> Void
    let replaySetup: () -> Void

    private var speechLine: String {
        let astra = AstraDictation()
        return dictation.speechModelActivity().homeLine(
            active: dictation.engineName, remote: astra.isEnabled ? astra.provider.name : nil
        )
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            SettingsCard {
                Button { homeSheet = .practice(KeyboardPractice()) } label: {
                    SettingsLinkLabel(
                        title: String(localized: "Try ZvuKey"),
                        detail: String(localized: "Practice Russian typing, symbols, swipes and dictation"),
                        icon: "hand.draw"
                    )
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("home.practice")

                SettingsDivider(leading: 50)
                Button { homeSheet = .report } label: {
                    SettingsLinkLabel(title: String(localized: "Report a problem"), icon: "envelope")
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("home.report")
            }

            SettingsCard {
                ForEach(Array(SettingsPage.allCases.enumerated()), id: \.element) { index, page in
                    if index > 0 {
                        SettingsDivider(leading: 50)
                    }
                    NavigationLink(value: SettingsRoute.page(page)) {
                        SettingsLinkLabel(
                            title: page.title, detail: page == .dictation ? speechLine : nil, icon: page.icon
                        )
                    }
                    .buttonStyle(.plain)
                }
            }

            SettingsCard {
                Button { openSettings(openURL) } label: {
                    SettingsLinkLabel(
                        title: String(localized: "iOS Settings"), icon: "gearshape", trailingIcon: "arrow.up.right"
                    )
                }
                .buttonStyle(.plain)

                SettingsDivider(leading: 50)

                Button(action: replaySetup) {
                    SettingsLinkLabel(title: String(localized: "Run setup again"), icon: "arrow.counterclockwise")
                }
                .buttonStyle(.plain)

                if let release = WhatsNew.current {
                    SettingsDivider(leading: 50)

                    Button {
                        showWhatsNew(release)
                    } label: {
                        SettingsLinkLabel(title: String(localized: "What's new"), icon: "newspaper")
                    }
                    .buttonStyle(.plain)
                }
            }

            SettingsCard {
                Button {
                    homeSheet = .acknowledgements
                } label: {
                    SettingsLinkLabel(title: String(localized: "Acknowledgements"), icon: "doc.text")
                }
                .buttonStyle(.plain)

                // Absent in a build without a report key (FeedbackRow).
                FeedbackRow(screen: "Home", dictation: dictation, divider: true)
            }
        }
    }
}
