import SwiftUI

struct LocalDictationDiagnosticsRow: View {
    @State private var open = SettingsSnapshotFixture.scene == "settings-dictation-diagnostics"
    @State private var enabled = LocalDictationReports().enabled

    var body: some View {
        Button {
            open = true
        } label: {
            SettingsLinkLabel(
                title: String(localized: "Keyboard diagnostics"),
                detail: enabled ? String(localized: "On") : String(localized: "Off"),
                icon: "waveform.path.ecg"
            )
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("dictation.diagnostics")
        .navigationDestination(isPresented: $open) {
            LocalDictationDiagnosticsPage()
        }
        .onAppear { enabled = LocalDictationReports().enabled }
    }
}

struct LocalDictationDiagnosticsPage: View {
    @Environment(\.scenePhase) private var scenePhase
    var reports = LocalDictationReports()
    @State private var enabled = false
    @State private var report: LocalDictationReport?

    var body: some View {
        SettingsPageScaffold(title: "Keyboard diagnostics") {
            SettingsCard {
                SettingsToggleRow(
                    title: String(localized: "Keep the latest report"),
                    detail: String(localized: "Available for 24 hours. Turning this off deletes the report."),
                    isOn: Binding(get: { enabled }, set: {
                        reports.enabled = $0
                        refresh()
                    }),
                    allowsLabelTap: true
                )
                .accessibilityIdentifier("diagnostics.enabled")
            }
            SettingsNote("""
                Only local dictation from the keyboard is included. ZvuKey skips Incognito, protected fields \
                and relay requests. Reports contain no audio or text from your messages.
                """)
                .padding(.horizontal, 16)
            if enabled {
                SettingsSectionHeader(title: "Latest report")
                if let report {
                    reportCard(report)
                } else {
                    SettingsCard {
                        SettingsNote("Dictate from the keyboard in a regular text field, then come back here.")
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(16)
                    }
                }
            }
        }
        .task(id: scenePhase) {
            guard scenePhase == .active else {
                report = nil
                return
            }
            refresh()
            if let expiry = reports.expiresAt {
                do {
                    try await Task.sleep(for: .seconds(max(0, expiry.timeIntervalSinceNow)))
                } catch {
                    return
                }
                refresh()
            }
        }
    }

    private func refresh() {
        enabled = reports.enabled
        report = reports.latest()
    }

    @ViewBuilder
    private func reportCard(_ report: LocalDictationReport) -> some View {
        SettingsCard {
            ForEach(report.rows, id: \.title) { row in
                LabeledContent(row.title, value: row.value)
                    .foregroundStyle(HexTheme.textBase, HexTheme.textMuted)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 12)
                    .frame(minHeight: 44)
                SettingsDivider()
            }
            ShareLink(item: report.shareText) {
                Label("Share report", systemImage: "square.and.arrow.up")
                    .frame(maxWidth: .infinity, minHeight: 48)
            }
            .accessibilityIdentifier("diagnostics.share")
        }
        Button(role: .destructive) {
            reports.clear()
            refresh()
        } label: {
            Text("Clear report")
                .frame(maxWidth: .infinity, minHeight: 48)
        }
        .accessibilityIdentifier("diagnostics.clear")
    }
}

extension LocalDictationReport {
    struct Row {
        let title: String
        let value: String
    }

    var rows: [Row] {
        let result: String = switch outcome {
        case .recognized: String(localized: "Recognized")
        case .noWords: String(localized: "No words recognized")
        case .failed: String(localized: "Couldn’t transcribe")
        }
        let location = source == .warm ? String(localized: "ZvuKey app") : String(localized: "Keyboard")
        let unknown = String(localized: "Unavailable")
        var items = [
            Row(title: String(localized: "Result"), value: result),
            Row(title: String(localized: "Ran in"), value: location),
            Row(title: String(localized: "Speech model"), value: recognizer?.name ?? unknown)
        ]
        if let fallback {
            items.append(Row(title: String(localized: "Fallback reason"), value: fallback.label))
        }
        items.append(Row(title: String(localized: "Stop to result"), value: String(localized: "\(milliseconds) ms")))
        let memory = freeMiB.map { String(localized: "\($0) MiB") } ?? unknown
        items.append(Row(title: String(localized: "Free keyboard memory at stop"), value: memory))
        return items
    }

    var shareText: String {
        let title = String(localized: "ZvuKey keyboard diagnostics")
        return ([title] + rows.map { $0.title + " — " + $0.value }).joined(separator: "\n")
    }
}

private extension LocalDictationReport.Fallback {
    var label: String {
        switch self {
        case .memory: String(localized: "Low keyboard memory")
        case .duration: String(localized: "Recording too long")
        case .loading: String(localized: "Model still loading")
        case .busy: String(localized: "Model busy")
        case .unavailable: String(localized: "Model unavailable")
        case .empty: String(localized: "First model returned no words")
        case .failed: String(localized: "First model failed")
        }
    }
}
