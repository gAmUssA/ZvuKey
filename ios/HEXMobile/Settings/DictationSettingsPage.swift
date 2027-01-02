import SwiftUI

struct DictationSettingsPage: View {
    let dictation: DictationController
    @State private var showsTest = false
    @State private var translation: String?
    @Environment(\.scenePhase) private var scene

    private var language: String {
        let input: String = if dictation.englishOnly {
            String(localized: "English only")
        } else if let identifier = dictation.dictationLanguage {
            SpeechLanguagePicker.displayName(for: identifier)
        } else {
            String(localized: "Automatic")
        }
        guard let translation else { return input }
        return input + " → " + translation
    }

    private var microphone: String {
        let choice = dictation.microphone.label
        if dictation.warmDuration == .off { return choice }
        let duration = dictation.warmDuration.shortLabel
        return String(localized: "\(choice) · Keep active for \(duration)")
    }

    var body: some View {
        SettingsPageScaffold(title: "Dictation") {
            SpeechModelSummary(dictation: dictation)

            SettingsSectionHeader(title: "Voice")
            SettingsCard {
                NavigationLink(value: SettingsRoute.language) {
                    SettingsLinkLabel(
                        title: String(localized: "Language and translation"), detail: language, icon: "globe"
                    )
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("dictation.language")
                SettingsDivider()
                NavigationLink(value: SettingsRoute.microphone) {
                    SettingsLinkLabel(
                        title: String(localized: "Microphone"),
                        detail: microphone,
                        icon: "mic"
                    )
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("dictation.microphone")
            }

            SettingsSectionHeader(title: "Text")
            SettingsCard {
                NavigationLink(value: SettingsRoute.formatting) {
                    SettingsLinkLabel(
                        title: String(localized: "Style and formatting"),
                        detail: dictation.style.label,
                        icon: "textformat"
                    )
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("dictation.formatting")
                SettingsDivider()
                NavigationLink(value: SettingsRoute.vocabulary) {
                    SettingsLinkLabel(
                        title: String(localized: "Vocabulary and cleanup"),
                        icon: "character.book.closed"
                    )
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("dictation.vocabulary")
                SettingsDivider()
                RussianReviewRow()
            }

            SettingsSectionHeader(title: "Tests and diagnostics")
            SettingsCard {
                Button { showsTest = true } label: {
                    SettingsLinkLabel(
                        title: String(localized: "Test dictation"),
                        detail: String(localized: "Record a phrase and check the response time."),
                        icon: "waveform"
                    )
                }
                .buttonStyle(.plain)
                .disabled(!dictation.canTestDictation)
                .accessibilityIdentifier("dictation.test")
                SettingsDivider()
                LocalDictationDiagnosticsRow()
            }
        }
        .sheet(isPresented: $showsTest) {
            DictationResultSheet(dictation: dictation)
        }
        .onAppear(perform: refreshTranslation)
        .onChange(of: scene) { if scene == .active { refreshTranslation() } }
    }

    private func refreshTranslation() {
        let settings = DictationTranslationSettings()
        translation = settings.isEnabled ? SpeechLanguagePicker.displayName(for: settings.targetLanguage) : nil
    }
}

struct DictationLanguagePage: View {
    let dictation: DictationController

    var body: some View {
        SettingsPageScaffold(title: "Language and translation") {
            SettingsCard {
                DictationLanguageRow(dictation: dictation)

                SettingsDivider()
                EnglishOnlyRow(dictation: dictation)

                SettingsDivider()

                TranslateDictationRow()
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    .frame(minHeight: 50)
            }
        }
    }
}

struct DictationFormattingPage: View {
    let dictation: DictationController
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var revision = 0

    private var showsStyleFormatting: Bool {
        dictation.style != .verbatim
    }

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

    var body: some View {
        SettingsPageScaffold(title: "Style and formatting") {
            SettingsCard {
                HStack(spacing: 12) {
                    SettingsRowLabel(title: String(localized: "Style"))
                    Spacer(minLength: 8)
                    Menu {
                        ForEach(DictationStyle.allCases, id: \.self) { candidate in
                            Button {
                                dictation.setStyle(candidate)
                            } label: {
                                if dictation.style == candidate {
                                    Label(candidate.label, systemImage: "checkmark")
                                } else {
                                    Text(candidate.label)
                                }
                            }
                        }
                    } label: {
                        SettingsMenuValue(value: dictation.style.label)
                    }
                }
                .padding(.horizontal, 16)
                .frame(minHeight: 48)
            }
            SettingsSectionHeader(title: "Formatting")
            SettingsCard {
                // After the style, on every path (`DictationPipeline`). Casual lowercases sentence
                // starts by itself, which read as this switch not working (TestFlight build 149).
                SettingsToggleRow(
                    title: String(localized: "Lowercase"),
                    detail: dictation.style == .casual
                        ? String(localized: "Casual starts sentences lowercase anyway. Pick Polished for capitals.")
                        : nil,
                    isOn: toggleBinding(
                        { DictationLowercaseSettings().isEnabled },
                        { DictationLowercaseSettings().isEnabled = $0 }
                    )
                )

                SettingsDivider()

                // Inside the style, on every path (`SpokenLists`).
                SettingsToggleRow(
                    title: String(localized: "Format lists"),
                    detail: String(localized: "Say “first, second” or “bullet” for a list"),
                    isOn: toggleBinding(
                        { DictationListSettings().isEnabled },
                        { DictationListSettings().isEnabled = $0 }
                    )
                )

                // Spoken punctuation, Numbers as digits, and End with a period are ignored in
                // Verbatim, so hide them when Verbatim is active.
                if showsStyleFormatting {
                    SettingsDivider()

                    SettingsToggleRow(
                        title: String(localized: "Spoken punctuation"),
                        detail: String(localized: "Say “comma” or “question mark”"),
                        isOn: toggleBinding(
                            { DictationPunctuationSettings().isEnabled },
                            { DictationPunctuationSettings().isEnabled = $0 }
                        )
                    )

                    SettingsDivider()

                    SettingsToggleRow(
                        title: String(localized: "Numbers as digits"),
                        detail: String(localized: "“Five point five” becomes 5.5"),
                        isOn: toggleBinding(
                            { DictationNumberSettings().isEnabled },
                            { DictationNumberSettings().isEnabled = $0 }
                        )
                    )

                    SettingsDivider()

                    SettingsToggleRow(
                        title: String(localized: "End with a period"),
                        detail: String(localized: "Off still keeps ? and !"),
                        isOn: toggleBinding(
                            { DictationPeriodSettings().isEnabled },
                            { DictationPeriodSettings().isEnabled = $0 }
                        )
                    )
                }
            }
        }
        .animation(HexMotion.settleAnimation(reduceMotion: reduceMotion), value: showsStyleFormatting)
    }
}

struct DictationVocabularyPage: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var cleanup = CleanupTaggerSettings().isEnabled
    @State private var customVocabularyOn = CustomVocabularySettings().isEnabled

    var body: some View {
        SettingsPageScaffold(title: "Vocabulary and cleanup") {
            SettingsCard {
                SettingsToggleRow(
                    title: String(localized: "Clean up what I say"),
                    detail: String(localized: "Drops ums, repeats and corrected words"),
                    isOn: $cleanup
                )
                SettingsDivider()
                SettingsToggleRow(
                    title: String(localized: "Custom vocabulary"),
                    detail: String(localized: "Spell names and terms your way"),
                    isOn: Binding(get: { customVocabularyOn }, set: { enabled in
                        CustomVocabularySettings().isEnabled = enabled
                        customVocabularyOn = enabled
                    })
                )
                .accessibilityIdentifier("dictation.vocabulary.enabled")
                if customVocabularyOn {
                    CustomVocabularyEditor()
                        .padding(.horizontal, 16)
                        .padding(.top, 2)
                        .padding(.bottom, 14)
                }
                HexWordsRows(isOn: customVocabularyOn)
            }
        }
        .onChange(of: cleanup) { _, enabled in
            CleanupTaggerSettings().isEnabled = enabled
            if enabled {
                CleanupV3Engine.shared.prepare()
            } else {
                CleanupV3Engine.shared.unload()
            }
        }
        .onAppear(perform: refreshVocabulary)
        .onReceive(NotificationCenter.default.publisher(for: .hexWordsListsDidChange)) { _ in
            refreshVocabulary()
        }
        .animation(HexMotion.settleAnimation(reduceMotion: reduceMotion), value: customVocabularyOn)
    }

    private func refreshVocabulary() {
        customVocabularyOn = CustomVocabularySettings().isEnabled
    }
}

struct DictationMicrophonePage: View {
    let dictation: DictationController
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var revision = 0

    private var liveMode: LiveDictationMode {
        _ = revision
        return LiveDictationMode.read()
    }

    var body: some View {
        SettingsPageScaffold(title: "Microphone") {
            SettingsCard {
                // Available on every iOS version; Off remains the iOS 26+ default.
                VStack(alignment: .leading, spacing: 4) {
                    SettingsAdaptiveRow(title: String(localized: "Keep mic warm")) {
                        SettingsSegments(
                            items: WarmSessionDuration.allCases,
                            selected: dictation.warmDuration,
                            label: \.shortLabel,
                            onSelect: { duration in
                                withAnimation(HexMotion.settleAnimation(reduceMotion: reduceMotion)) {
                                    dictation.selectWarmDuration(duration)
                                }
                            }
                        )
                    }
                    // A privacy point too: the microphone stays open for the time picked.
                    // Under the row, full width: beside the four segments it wrapped to three
                    // lines.
                    Text("A duration warms the mic when you open ZvuKey, so keyboard dictation starts at once and your music keeps playing. Shows iOS’s orange mic indicator while active.")
                        .font(.footnote)
                        .foregroundStyle(HexTheme.textMuted)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .frame(minHeight: 50)

                SettingsDivider()

                // With a car, headset or headphones connected (`MicrophoneRoute`).
                HStack(spacing: 12) {
                    SettingsRowLabel(
                        title: String(localized: "Microphone"),
                        detail: dictation.microphone.detail
                    )
                    Spacer(minLength: 8)
                    Menu {
                        ForEach(MicrophoneChoice.allCases, id: \.self) { candidate in
                            Button {
                                dictation.setMicrophone(candidate)
                            } label: {
                                if dictation.microphone == candidate {
                                    Label(candidate.label, systemImage: "checkmark")
                                } else {
                                    Text(candidate.label)
                                }
                            }
                        }
                    } label: {
                        SettingsMenuValue(value: dictation.microphone.label)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .frame(minHeight: 50)
            }

            // While the keyboard records by itself (iOS 26 and later): one 3-way choice for live
            // words instead of two interacting switches.
            if #available(iOS 26.0, *), !dictation.engine.isGigaAM {
                SettingsCard {
                    SettingsAdaptiveRow(
                        title: String(localized: "Live words"),
                        detail: liveMode.detail
                    ) {
                        SettingsSegments(
                            items: LiveDictationMode.allCases,
                            selected: liveMode,
                            label: \.label,
                            onSelect: { mode in
                                mode.write()
                                revision += 1
                            }
                        )
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    .frame(minHeight: 50)
                }
            }
        }
    }
}
