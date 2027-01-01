import SwiftUI

struct DictationResultSheet: View {
    let dictation: DictationController
    var home = false
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.verticalSizeClass) private var verticalSize
    @AccessibilityFocusState private var titleFocused: Bool
    @State private var trial = DictationTest()
    @State private var detailHeight: CGFloat = 190

    private var result: DictationResult? {
        guard home else { return trial.result }
        guard let stats = dictation.transcriptStats else { return nil }
        return DictationResult(text: dictation.transcript, stats: stats)
    }

    private var testing: Bool { !home && dictation.activeTest === trial }
    private var scrollTitle: Bool { typeSize.isAccessibilitySize }
    private var scrollControls: Bool { scrollTitle && verticalSize == .compact && result != nil }

    var body: some View {
        VStack(spacing: 0) {
            if !scrollTitle { header }
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    if scrollTitle { header }
                    if let result {
                        DictationResultDetails(result: result)
                        if testing, trial.playback == .unavailable {
                            Text("Can’t play this recording. Try another test.")
                                .font(.footnote)
                                .foregroundStyle(HexTheme.textMuted)
                        }
                    } else if !home {
                        prompt
                    }
                    if scrollControls { controls }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.vertical, 8)
                .onGeometryChange(for: CGFloat.self) { $0.size.height.rounded(.up) } action: {
                    detailHeight = $0
                }
            }
            .scrollBounceBehavior(.basedOnSize)
            .id(result != nil)
            if !scrollControls {
                controls.padding(.vertical, 12)
            }
        }
        .padding(.horizontal, 20)
        .frame(maxWidth: 560)
        .foregroundStyle(HexTheme.textBase)
        .presentationBackground(HexTheme.bgBase)
        .presentationSizing(.form)
        .presentationDetents(detents)
        .presentationDragIndicator(.visible)
        .onChange(of: result != nil) { _, ready in
            if home, !ready { dismiss() }
            titleFocused = true
        }
        .onChange(of: testing) { wasTesting, active in
            if wasTesting, !active { dismiss() }
        }
        .onChange(of: scenePhase) { _, phase in
            if phase != .active { trial.stopPlayback() }
            if phase == .background { close() }
        }
        .onDisappear { dictation.closeTest(trial) }
    }

    private var detents: Set<PresentationDetent> {
        guard typeSize < .xxLarge else { return [.large] }
        // The title and controls stay outside the scrollable transcript.
        let chrome: CGFloat = 68 + 74
        return [.height(max(320, detailHeight + chrome + 16)), .large]
    }

    private var header: some View {
        HStack(spacing: 10) {
            if !scrollTitle {
                ZvuKeyMark(size: 24, color: HexTheme.agentBlue, isActive: testing && dictation.isRecording)
                    .accessibilityHidden(true)
            }
            Text(result == nil ? "Test dictation" : "Dictation result")
                .font(.title3.bold())
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
                .accessibilityFocused($titleFocused)
                .accessibilityIdentifier("dictation.test.title")
            Spacer(minLength: 0)
            Button(action: close) {
                Image(systemName: "xmark")
                    .resizable()
                    .scaledToFit()
                    .font(.subheadline.bold())
                    .frame(width: 14, height: 14)
                    .frame(width: 32, height: 32)
                    .background(HexTheme.layer02, in: Circle())
                    .frame(width: 44, height: 44)
                    .contentShape(Circle())
            }
            .accessibilityLabel("Close")
            .accessibilityIdentifier("dictation.test.close")
        }
        .padding(.top, 18)
        .padding(.bottom, 6)
    }

    @ViewBuilder private var prompt: some View {
        let language = Locale(identifier: dictation.transcriptionLanguageID)
        VStack(alignment: .leading, spacing: 12) {
            Text(verbatim: dictation.engineName + " · " + dictation.transcriptionLanguage)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(HexTheme.agentBlue)
            if ["ru", "en", "uk"].contains(language.language.languageCode?.identifier ?? "") {
                Text(verbatim: GuidedDictation.Sample(locale: language).rawValue)
                    .font(.title3.weight(.medium))
            } else {
                Text("Say a short sentence in your dictation language.")
            }
            if testing, dictation.isRecording {
                HStack {
                    AppDictationScope(dictation: dictation, phase: .recording, leading: 4, trailing: 4, fade: 4)
                        .frame(height: 36)
                    Text(verbatim: HexTheme.formatClock(TimeInterval(dictation.recordingWholeSeconds)))
                        .font(.headline.monospacedDigit())
                }
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(HexTheme.layer02, in: RoundedRectangle(cornerRadius: HexTheme.cardRadius))
        if testing, case let .failed(message) = dictation.phase {
            Text(message).accessibilityIdentifier("dictation.test.error")
        } else if testing, dictation.phase == .ready {
            Text("No words recognized. Try a longer phrase.")
                .accessibilityIdentifier("dictation.test.empty")
        } else {
            Text("This test stays on your iPhone. Replay is available until you close the test or leave the app.")
                .font(.subheadline)
                .foregroundStyle(HexTheme.textMuted)
        }
    }

    @ViewBuilder private var controls: some View {
        if home {
            action("Close", id: "done", perform: close)
        } else if let result {
            let layout = typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(spacing: 10))
                : AnyLayout(HStackLayout(spacing: 10))
            layout {
                if trial.playback != .unavailable {
                    replay(duration: result.stats.durationLabel)
                }
                action("Record again", icon: "mic.fill", id: "again", perform: record)
                    .disabled(!dictation.canTestDictation)
            }
        } else if testing, dictation.isRecording {
            action("Stop", icon: "stop.fill", id: "stop") { dictation.finishFromApp() }
        } else if testing, dictation.phase == .transcribing || dictation.phase == .requestingPermission {
            ProgressView(dictation.phase == .transcribing ? "Transcribing" : "Starting microphone…")
                .frame(minHeight: 48)
        } else {
            action("Record", icon: "mic.fill", id: "record", perform: record)
                .disabled(!dictation.canTestDictation)
        }
    }

    private func replay(duration: String) -> some View {
        let playing = trial.playback == .playing
        return Button { trial.togglePlayback(using: dictation) } label: {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 8) {
                    Image(systemName: playing ? "pause.fill" : "play.fill")
                    Text(playing ? "Pause" : "Play")
                    Text(verbatim: duration).monospacedDigit()
                }
                .fixedSize()
                Text(playing ? "Pause" : "Play").fixedSize(horizontal: false, vertical: true)
            }
            .font(.callout.weight(.semibold))
            .padding(8)
            .frame(maxWidth: .infinity, minHeight: 50)
            .background(HexTheme.layer02, in: RoundedRectangle(cornerRadius: 25))
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("dictation.test.replay")
    }

    private func action(
        _ title: LocalizedStringKey, icon: String? = nil, id: String, perform: @escaping () -> Void
    ) -> some View {
        Button(action: perform) {
            HStack(spacing: 8) {
                if let icon, !typeSize.isAccessibilitySize { Image(systemName: icon) }
                Text(title).fixedSize(horizontal: false, vertical: true)
            }
            .font(.callout.weight(.semibold))
            .foregroundStyle(HexTheme.textContrast)
            .padding(8)
            .frame(maxWidth: .infinity, minHeight: 50)
            .background(HexTheme.bgContrast, in: RoundedRectangle(cornerRadius: 25))
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("dictation.test." + id)
    }

    private func record() {
        dictation.startTest(trial)
    }

    private func close() {
        dictation.closeTest(trial)
        dismiss()
    }
}
