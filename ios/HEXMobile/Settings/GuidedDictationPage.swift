import SwiftUI

struct GuidedDictationPage: View {
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.dynamicTypeSize) private var textSize
    @AccessibilityFocusState private var focusStep: Bool
    @State private var guide: GuidedDictation
    @State private var sample = GuidedDictation.Sample(locale: .current)
    @State private var checked = false
    private let reports: LocalDictationReports

    init(reports: LocalDictationReports) {
        self.reports = reports
        let group = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: KeyboardBridge.appGroup)
        _guide = State(initialValue: GuidedDictation(reports: reports, relay: AstraDictation(), shared: group != nil))
    }

    var body: some View {
        SettingsPageScaffold(title: "Guided dictation test") {
            if scenePhase == .active {
                Text(heading)
                    .font(.headline)
                    .foregroundStyle(HexTheme.textBase)
                    .accessibilityAddTraits(.isHeader)
                    .accessibilityFocused($focusStep)
                    .accessibilityIdentifier("guide.heading")
                content
                if guide.deadline != nil {
                    Button {
                        guide.cancel()
                    } label: {
                        Text(resetTitle)
                            .frame(maxWidth: .infinity, minHeight: 48)
                    }
                    .accessibilityIdentifier("guide.reset")
                }
            }
        }
        .onChange(of: scenePhase, initial: true) { _, phase in
            if phase == .active { guide.refresh() }
        }
        .onChange(of: guide.step) { _, _ in
            checked = false
            focusStep = true
        }
        .task(id: guide.deadline) {
            guard let deadline = guide.deadline else { return }
            do {
                try await Task.sleep(for: .seconds(max(0, deadline.timeIntervalSinceNow)))
            } catch {
                return
            }
            guide.refresh()
        }
        .onDisappear { guide.cancel() }
    }

    private var resetTitle: LocalizedStringKey {
        if case .finished = guide.step { return "Start over" }
        return "Cancel test"
    }

    private var heading: LocalizedStringKey {
        switch guide.step {
        case .noGroup, .needsConsent, .incognito, .relay, .ready: "Compare two attempts"
        case .expired: "Test expired"
        case .waiting: guide.isSecond ? "Second attempt" : "First attempt"
        case .review: guide.isSecond ? "Check the second result" : "Check the first result"
        case .finished: "Your results"
        }
    }

    @ViewBuilder private var content: some View {
        switch guide.step {
        case .noGroup:
            SettingsNote("The app and keyboard need a shared App Group.")
        case .needsConsent:
            SettingsNote("""
            Turn on reports to measure the wait after Stop. Reports contain no audio or message text. \
            Sharing is up to you.
            """)
            SettingsCard {
                LocalReportToggle(reports: reports, enabled: false) { guide.refresh() }
            }
        case .incognito:
            SettingsNote("The test is unavailable while Incognito is on. No new reports are saved.")
        case .relay:
            SettingsNote("This test only works with local dictation. Turn off remote dictation before starting.")
        case .ready, .expired:
            introduction
        case .waiting:
            instructions
        case let .review(result):
            review(result)
        case let .finished(comparison):
            results(comparison)
        }
    }

    @ViewBuilder
    private var introduction: some View {
        SettingsNote("""
        Read the same sentence twice in Notes using the ZvuKey keyboard with Full Access. \
        Keep your speech model and mic session the same.
        """)
        SettingsCard {
            ViewThatFits(in: .horizontal) {
                if !textSize.isAccessibilitySize {
                    languagePicker.pickerStyle(.segmented).fixedSize(horizontal: true, vertical: false)
                }
                languagePicker.pickerStyle(.menu)
            }
            .accessibilityIdentifier("guide.sample")
            .padding([.top, .horizontal], 16)
            sampleText
        }
        SettingsNote("The sample language doesn’t change your dictation settings.")
        SettingsNote("""
        Finish within 10 minutes. Leaving this page clears the comparison. \
        Keyboard diagnostics still keeps the latest report.
        """)
        action("Start first attempt", id: "guide.start") { guide.start() }
    }

    private var languagePicker: some View {
        Picker("Sample language", selection: $sample) {
            Text(verbatim: "English").tag(GuidedDictation.Sample.english)
            Text(verbatim: "Русский").tag(GuidedDictation.Sample.russian)
            Text(verbatim: "Українська").tag(GuidedDictation.Sample.ukrainian)
        }
    }

    private var sampleText: some View {
        Text(verbatim: sample.rawValue)
            .font(.title3.weight(.medium))
            .foregroundStyle(HexTheme.textBase)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(16)
            .accessibilityIdentifier("guide.sentence")
    }

    @ViewBuilder
    private var instructions: some View {
        SettingsCard { sampleText }
        SettingsNote("""
        Open a blank note. Tap the ZvuKey waveform and read the sentence once. \
        Tap Stop, wait for the result, then come back here.
        """)
        action("Check for a new report", id: "guide.check") {
            guide.refresh()
            checked = true
        }
        if checked {
            SettingsNote("""
            No new report yet. Check Full Access and use ZvuKey’s waveform in a regular text field. \
            Wait for dictation to finish before switching apps.
            """)
            .accessibilityIdentifier("guide.missing")
        }
    }

    @ViewBuilder
    private func review(_ result: LocalDictationReport) -> some View {
        SettingsCard { LocalReportRows(report: result) }
        if result.outcome == .recognized {
            SettingsNote("Use this result only if it came from reading the sample. ZvuKey can’t check the words here.")
            action(guide.isSecond ? "Compare results" : "Use result and start second attempt", id: "guide.use") {
                guide.confirm()
            }
        } else {
            SettingsNote("This attempt didn’t return words. Check the microphone and try the same sentence again.")
        }
        Button {
            guide.retry()
        } label: {
            Text("Retry this attempt")
                .frame(maxWidth: .infinity, minHeight: 48)
        }
        .accessibilityIdentifier("guide.retry")
    }

    @ViewBuilder
    private func results(_ comparison: GuidedDictation.Comparison) -> some View {
        if let difference = comparison.difference {
            Text(summary(difference))
                .font(.title3.weight(.medium))
                .foregroundStyle(HexTheme.textBase)
                .accessibilityIdentifier("guide.difference")
            SettingsNote("These times show the wait after Stop. Speaking time and accuracy aren’t measured.")
        } else {
            SettingsNote(explanation(comparison))
                .accessibilityIdentifier("guide.different")
        }
        SettingsSectionHeader(title: "First attempt")
        SettingsCard { LocalReportRows(report: comparison.first) }
        SettingsSectionHeader(title: "Second attempt")
        SettingsCard { LocalReportRows(report: comparison.second) }
        SettingsNote("Free keyboard memory is the space left for the keyboard at Stop. It can change between attempts.")
    }

    private func explanation(_ comparison: GuidedDictation.Comparison) -> LocalizedStringKey {
        if comparison.first.recognizer != comparison.second.recognizer {
            return "Different models handled these attempts. Repeat with the same model to compare times."
        }
        if comparison.first.source != comparison.second.source {
            return "One attempt ran in the keyboard and one in the app. Keep the same mic session to compare times."
        }
        return "The fallback changed between attempts. Check the reason in each report before comparing times."
    }

    private func summary(_ difference: Int) -> LocalizedStringKey {
        if difference == 0 { return "Both results took the same time after Stop." }
        if difference < 0 { return "The second result arrived \(abs(difference)) ms sooner." }
        return "The second result arrived \(difference) ms later."
    }

    private func action(_ title: LocalizedStringKey, id: String, tap: @escaping () -> Void) -> some View {
        Button(action: tap) {
            Text(title)
                .foregroundStyle(HexTheme.textContrast)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity)
                .multilineTextAlignment(.center)
        }
        .buttonStyle(.borderedProminent)
        .tint(HexTheme.bgContrast)
        .controlSize(.large)
        .accessibilityIdentifier(id)
    }
}
