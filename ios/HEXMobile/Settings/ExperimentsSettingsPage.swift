import SwiftUI

/// Settings › Labs: the experiments Jex keeps, grouped by domain (Dictation, Keyboard layout,
/// Typing), off until turned on, except Learn where I tap (Adaptive touch), which is on until
/// turned off. They live in the App Group so the keyboard reads them too. The rest were
/// promoted or pinned off (`RetiredLabs`).
struct ExperimentsSettingsPage: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var phase
    @State private var revision = 0
    @State private var cleanupAvailability = AppleIntelligenceCleanupAvailability.current
    @State private var adaptiveTouchStatus = AdaptiveTouchStatus.sessionOnly
    @State private var showingDiagnostics = false
    @State private var choosingProvider = false
    @State private var checkingAstra = false
    @State private var relayFailure: AstraReadiness?
    @State private var confirmingAstra = false
    @State private var confirmingStream = false
    @State private var checkingStream = false
    @State private var confirmingPhrases = false
    @State private var checkingPhrases = false
    @State private var confirmingWork = false
    @State private var checkingWork = false
    @State private var confirmingTouchReset = false

    private func toggleBinding(_ get: @escaping () -> Bool, _ set: @escaping (Bool) -> Void) -> Binding<Bool> {
        Binding(
            get: {
                _ = revision
                return get()
            },
            set: { value in
                set(value)
                revision += 1
            }
        )
    }

    private func keyboardBinding(_ keyPath: WritableKeyPath<FullKeyboardSettings, Bool>) -> Binding<Bool> {
        toggleBinding(
            { FullKeyboardSettings()[keyPath: keyPath] },
            {
                var current = FullKeyboardSettings()
                current[keyPath: keyPath] = $0
            }
        )
    }

    /// Adaptive touch as the keyboard runs it: on until turned off, though without Full
    /// Access only once turned on here (`AdaptiveTouchSettings.isEnabled(fullAccess:)`).
    private var adaptiveTouchOn: Bool {
        _ = revision
        return AdaptiveTouchSettings().isEnabled(fullAccess: KeyboardBridge().fullAccessSeenAt != nil)
    }

    private var astraEnabled: Bool {
        _ = revision
        return AstraDictation().isEnabled
    }

    private var selectedProvider: AstraProvider? {
        _ = revision
        return AstraDictation().selectedProvider
    }

    private var provider: AstraProvider { selectedProvider ?? .legacy }

    private var providerRow: some View {
        Button { choosingProvider = true } label: {
            HStack(spacing: 12) {
                SettingsRowLabel(title: String(localized: "Provider"))
                Spacer(minLength: 8)
                Text(verbatim: selectedProvider?.name ?? String(localized: "Choose a provider"))
                    .foregroundStyle(HexTheme.textMuted)
                    .multilineTextAlignment(.trailing)
                Image(systemName: "chevron.right")
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(HexTheme.textMuted)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .frame(minHeight: 54)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(checkingAstra || checkingStream || checkingPhrases || checkingWork)
        .sheet(isPresented: $choosingProvider) {
            DictationProviderPicker(current: selectedProvider) { selection in
                AstraDictation().selectProvider(selection)
                revision += 1
            }
        }
    }

    private var suggestionBlocksOn: Bool {
        _ = revision
        return SuggestionBlockSettings().isEnabled
    }

    private var keyboardThemesOn: Bool {
        _ = revision
        return FullKeyboardSettings().keyboardThemesEnabled
    }

    var body: some View {
        SettingsPageScaffold(title: "Labs") {
            dictationSection
            layoutSection
            typingSection

            // Testers tell the team how an experiment went (absent without a report key).
            if Feedback.isAvailable {
                SettingsCard {
                    FeedbackRow(screen: "Settings › Labs", dictation: DictationController.shared)
                }
                .padding(.top, 8)
            }
        }
        .animation(HexMotion.settleAnimation(reduceMotion: reduceMotion), value: adaptiveTouchOn)
        .animation(HexMotion.settleAnimation(reduceMotion: reduceMotion), value: keyboardThemesOn)
        .animation(HexMotion.settleAnimation(reduceMotion: reduceMotion), value: suggestionBlocksOn)
        .onChange(of: phase) { _, next in
            if next == .active { revision += 1 }
        }
        .alert("Relay check failed", isPresented: Binding(
            get: { relayFailure != nil },
            set: { if !$0 { relayFailure = nil } }
        ), presenting: relayFailure) { reason in
            if reason == .providerChanged {
                Button("Choose a provider") { choosingProvider = true }
            }
            Button("OK", role: .cancel) {}
        } message: { reason in
            Text(reason.message)
        }
        .onAppear {
            cleanupAvailability = AppleIntelligenceCleanupAvailability.current
            refreshAdaptiveTouchStatus()
            revision += 1
        }
    }

    private var workRow: some View {
        SettingsToggleRow(
            title: String(localized: "Work context"),
            detail: checkingWork ? String(localized: "Checking the work profile…")
                : String(localized: "Use your relay’s names, projects and technical terms. Dictate for up to 60 seconds."),
            isOn: toggleBinding({ AstraDictation().usesWorkContext }, { on in
                if on { confirmingWork = true } else { AstraDictation().usesWorkContext = false }
            })
        )
        .disabled(checkingWork || checkingStream || checkingPhrases)
        .task(id: checkingWork) {
            guard checkingWork else { return }
            let lab = AstraDictation()
            let check = await lab.checkRelay(streaming: lab.streamsAudio, phrases: lab.transcribesPhrases, context: true)
            guard !Task.isCancelled else { return }
            checkingWork = false
            if check == .ready && lab.isEnabled {
                lab.usesWorkContext = true
                revision += 1
            } else if check != .ready {
                relayFailure = check
            }
        }
        .alert("Share your work profile with \(provider.name)?", isPresented: $confirmingWork) {
            Button("Cancel", role: .cancel) {}
            Button("Turn On") { checkingWork = true }
        } message: {
            Text(AstraDictation.workDisclosure)
        }
    }

    private var streamRow: some View {
        SettingsToggleRow(
            title: String(localized: "Stream while speaking"),
            detail: checkingStream ? String(localized: "Checking the private server…")
                : String(localized: "Upload audio to your private server as you speak."),
            isOn: toggleBinding({ AstraDictation().streamsAudio }, { on in
                if on { confirmingStream = true } else { AstraDictation().streamsAudio = false }
            })
        )
        .disabled(checkingStream || checkingPhrases || checkingWork)
        .task(id: checkingStream) {
            guard checkingStream else { return }
            let lab = AstraDictation()
            let check = await lab.checkRelay(streaming: true, context: lab.usesWorkContext)
            guard !Task.isCancelled else { return }
            checkingStream = false
            if check == .ready {
                lab.streamsAudio = true
                revision += 1
            } else {
                relayFailure = check
            }
        }
        .alert("Stream to your private server?", isPresented: $confirmingStream) {
            Button("Cancel", role: .cancel) {}
            Button("Turn On") { checkingStream = true }
        } message: {
            Text(AstraDictation().streamDisclosure)
        }
    }

    private var phraseRow: some View {
        SettingsToggleRow(
            title: String(localized: "Transcribe during pauses"),
            detail: checkingPhrases ? String(localized: "Checking the private server…")
                : String(localized: "Transcribe completed phrases while you speak. You get one transcript after you stop."),
            isOn: toggleBinding({ AstraDictation().transcribesPhrases }, { on in
                if on { confirmingPhrases = true } else { AstraDictation().transcribesPhrases = false }
            })
        )
        .disabled(checkingPhrases || checkingWork)
        .task(id: checkingPhrases) {
            guard checkingPhrases else { return }
            let lab = AstraDictation()
            let check = await lab.checkRelay(phrases: true, context: lab.usesWorkContext)
            guard !Task.isCancelled else { return }
            checkingPhrases = false
            if check == .ready && lab.streamsAudio {
                lab.transcribesPhrases = true
                revision += 1
            } else if check != .ready {
                relayFailure = check
            }
        }
        .alert("Send phrases to \(provider.name) before you stop?", isPresented: $confirmingPhrases) {
            Button("Cancel", role: .cancel) {}
            Button("Turn On") { checkingPhrases = true }
        } message: {
            Text(AstraDictation().phraseDisclosure)
        }
    }

    @ViewBuilder
    private var dictationSection: some View {
        SettingsSectionHeader(title: "Dictation")

        SettingsCard {
            if AstraDictation.endpoint != nil {
                providerRow
                SettingsDivider()
            }
            if let provider = selectedProvider {
                SettingsToggleRow(
                    title: provider.dictationTitle,
                    detail: checkingAstra ? String(localized: "Checking the private server…") : String(localized: "Prefer this provider for short dictations, including auto-start. Tap the cloud or phone icon to see which engine ran."),
                    isOn: toggleBinding({ AstraDictation().isEnabled }, { on in
                        if on { confirmingAstra = true } else { AstraDictation().isEnabled = false }
                    })
                )
                .disabled(checkingAstra || checkingStream || checkingPhrases || checkingWork)
                .task(id: checkingAstra) {
                    guard checkingAstra else { return }
                    let check = await AstraDictation().checkRelay()
                    guard !Task.isCancelled else { return }
                    checkingAstra = false
                    if check == .ready {
                        AstraDictation().isEnabled = true
                        revision += 1
                    } else {
                        relayFailure = check
                    }
                }
                .alert("Send dictation audio to \(provider.name)?", isPresented: $confirmingAstra) {
                    Button("Cancel", role: .cancel) {}
                    Button("Turn On") { checkingAstra = true }
                } message: {
                    Text("Dictations up to 30 seconds, including auto-start and shortcuts, go through your relay to \(provider.name). The relay or provider may keep audio or text, even on failure. ZvuKey shares timing and outcome with the relay. Incognito stays on this iPhone.")
                }
                SettingsDivider()
                if astraEnabled {
                    let lab = AstraDictation()
                    let last = lab.recent.first?.report
                    Button { showingDiagnostics = true } label: {
                        SettingsLinkLabel(title: provider.diagnosticsTitle,
                                          detail: lab.maySend ? last?.summary(for: provider) ?? String(localized: "No recent attempts")
                                                              : AstraReadiness.incognito.message,
                                          icon: last?.resultSymbol)
                    }
                    .buttonStyle(.plain)
                    .sheet(isPresented: $showingDiagnostics, onDismiss: { revision += 1 }) { AstraDiagnosticsView() }
                    SettingsDivider()
                    if provider.context {
                        workRow
                        SettingsDivider()
                    }
                    streamRow
                    SettingsDivider()
                    if AstraDictation().streamsAudio {
                        phraseRow
                        SettingsDivider()
                    }
                }
            }

            SettingsToggleRow(
                title: String(localized: "Keyboard words in dictation"),
                detail: String(localized: "Give Apple Speech names and words you often type. They stay on this iPhone. Requires Learn how I type."),
                isOn: toggleBinding({ KeyboardSpeechHints().isEnabled }, { KeyboardSpeechHints().isEnabled = $0 })
            )
            .disabled(KeyboardBridge.sharedDefaults == nil)

            SettingsDivider()

            SettingsToggleRow(
                title: String(localized: "Voice isolation"),
                detail: String(localized: "Lets Mic Mode in Control Center isolate your voice. Other audio may go quiet, and Bluetooth headphones may drop to call quality while you dictate."),
                isOn: toggleBinding(
                    { VoiceIsolationSettings().isEnabled },
                    { VoiceIsolationSettings().isEnabled = $0 }
                )
            )

            SettingsDivider()

            SettingsToggleRow(
                title: String(localized: "Clean up with Apple Intelligence"),
                detail: cleanupAvailability.reason ?? String(localized: "Fixes misheard words on device"),
                isOn: toggleBinding(
                    { AppleIntelligenceCleanupSettings().isEnabled },
                    { AppleIntelligenceCleanupSettings().isEnabled = $0 }
                )
            )
            .disabled(!cleanupAvailability.isAvailable)
        }
    }

    @ViewBuilder
    private var layoutSection: some View {
        SettingsSectionHeader(title: "Keys")

        SettingsCard {
            SettingsToggleRow(
                title: String(localized: "Comma and period keys"),
                detail: String(localized: "Comma and period beside the space bar"),
                isOn: keyboardBinding(\.commaPeriodKeys)
            )

            SettingsDivider()

            SettingsToggleRow(
                title: String(localized: "Key colors"),
                isOn: keyboardBinding(\.keyboardThemesEnabled)
            )

            if keyboardThemesOn {
                SettingsDivider()
                KeyboardThemeRow(
                    theme: Binding(
                        get: {
                            _ = revision
                            return FullKeyboardSettings().keyboardTheme
                        },
                        set: { value in
                            FullKeyboardSettings().keyboardTheme = value
                            revision += 1
                        }
                    )
                )
            }
        }
    }

    @ViewBuilder
    private var typingSection: some View {
        SettingsSectionHeader(title: "Typing")

        SettingsCard {
            SettingsToggleRow(
                title: String(localized: "Learn where I tap"),
                detail: String(localized: "Moves each key's target to where you actually tap it"),
                isOn: toggleBinding(
                    { AdaptiveTouchSettings().isEnabled(fullAccess: KeyboardBridge().fullAccessSeenAt != nil) },
                    { enabled in
                        AdaptiveTouchSettings().isEnabled = enabled
                        refreshAdaptiveTouchStatus()
                    }
                )
            )

            if adaptiveTouchOn {
                Text(adaptiveTouchStatusText)
                    .font(.footnote)
                    .foregroundStyle(HexTheme.textMuted)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 16)
                    .padding(.bottom, 10)
                    .accessibilityIdentifier("adaptive-touch-status")

                SettingsDivider()

                // Jex: upstream's Labs › Shift key targets (adaptive hit-testing) isn't offered; it
                // stays off (`FullKeyboardSettings.adaptiveTouchHitTest`) until it earns a default.

                Button {
                    confirmingTouchReset = true
                } label: {
                    Text("Reset touch learning")
                        .font(.body)
                        .foregroundStyle(HexTheme.danger)
                        .frame(maxWidth: .infinity, minHeight: 50, alignment: .leading)
                        .padding(.horizontal, 16)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .confirmationDialog("Reset touch learning?", isPresented: $confirmingTouchReset, titleVisibility: .visible) {
                    Button("Reset touch learning", role: .destructive) {
                        AdaptiveTouchSettings().requestReset()
                        refreshAdaptiveTouchStatus()
                    }
                }
            }

            SettingsDivider()

            SettingsToggleRow(
                title: String(localized: "Two-thumb selection"),
                detail: String(localized: "While you hold the space bar to move the cursor, a second thumb selects text"),
                isOn: keyboardBinding(\.twoThumbSelection)
            )

            SettingsDivider()

            SettingsToggleRow(
                title: String(localized: "Steadier key haptics"),
                detail: String(localized: "A different way to play key taps. Try it if taps drop while you type fast."),
                isOn: keyboardBinding(\.coreHapticsKeyTicks)
            )

            SettingsDivider()

            SettingsToggleRow(
                title: String(localized: "Pull down to undo autocorrect"),
                detail: String(localized: "Drag down from the suggestion bar right after a correction to put your word back"),
                isOn: keyboardBinding(\.pullDownToUndoAutocorrect)
            )

            SettingsDivider()

            SettingsToggleRow(
                title: String(localized: "Slide onto Delete"),
                detail: String(localized: "Missed Delete? Slide from a neighboring letter onto the Delete key. Hold there to repeat."),
                isOn: keyboardBinding(\.slideToDelete)
            )

            SettingsDivider()

            SettingsToggleRow(
                title: String(localized: "Delete slider"),
                detail: String(
                    localized: "Slide left from Delete to preview words. Lift to delete or slide back to cancel."
                ),
                isOn: keyboardBinding(\.deleteSlider),
                allowsLabelTap: true
            )
            .accessibilityIdentifier("labs.deleteSlider")

            SettingsDivider()

            SettingsToggleRow(
                title: String(localized: "Emoji shortcodes"),
                detail: String(localized: "Type a colon and a name, like :pizza, to pick an emoji"),
                isOn: keyboardBinding(\.emojiShortcodes)
            )

            SettingsDivider()

            SettingsToggleRow(
                title: String(localized: "Don't suggest words"),
                detail: String(localized: "Hold a suggested word to stop the keyboard offering it"),
                isOn: toggleBinding(
                    { SuggestionBlockSettings().isEnabled },
                    { SuggestionBlockSettings().isEnabled = $0 }
                )
            )

            if suggestionBlocksOn {
                SuggestionBlocksEditor()
                    .padding(.horizontal, 16)
                    .padding(.bottom, 12)
            }
        }
    }

    private var adaptiveTouchStatusText: String {
        switch adaptiveTouchStatus {
        case .sessionOnly:
            String(localized: "Without Full Access, resets when the keyboard closes")
        case .learning(let taps):
            String(localized: "Learning: \(taps) of \(AdaptiveTouchModel.activeTaps) taps")
        case .active:
            String(localized: "Active, using your own key centers")
        }
    }

    private func refreshAdaptiveTouchStatus() {
        adaptiveTouchStatus = SettingsSnapshotFixture.adaptiveTouchStatus
            ?? AdaptiveTouchStatus.current(fullAccessConfirmed: KeyboardBridge().fullAccessSeenAt != nil)
    }
}

/// Experiments › Key colors: the colour the full keyboard's keys take while it's on.
private struct KeyboardThemeRow: View {
    @Binding var theme: KeyboardTheme

    var body: some View {
        HStack(spacing: 12) {
            SettingsRowLabel(title: String(localized: "Color"))
            Spacer(minLength: 8)
            Menu {
                ForEach(KeyboardTheme.allCases, id: \.self) { option in
                    Button {
                        theme = option
                    } label: {
                        if theme == option {
                            Label(option.name, systemImage: "checkmark")
                        } else {
                            Text(option.name)
                        }
                    }
                }
            } label: {
                SettingsMenuValue(value: theme.name)
            }
        }
        .padding(.horizontal, 16)
        .frame(minHeight: 50)
    }
}
