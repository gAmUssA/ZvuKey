import SwiftUI

/// The first choice comes before speech setup, including when the app has no network.
struct KeyboardWelcome: View {
    @Environment(\.openURL) private var openURL
    @Environment(\.dynamicTypeSize) private var typeSize
    let monitor: KeyboardSetupMonitor
    let skip: () -> Void
    let startTyping: () -> Void
    let setUpDictation: () -> Void

    var body: some View {
        GeometryReader { geometry in
            welcome(short: geometry.size.height < 760)
        }
    }

    private func welcome(short: Bool) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: short ? 12 : 24) {
                welcomeHeader
                VStack(alignment: .leading, spacing: 12) {
                    Text("Type Russian on QWERTY")
                        .font(short ? .title.bold() : .largeTitle.bold())
                        .accessibilityAddTraits(.isHeader)
                    Text("""
                        Tap or swipe on Latin keys to write in Cyrillic. \
                        Slide across the space bar to switch languages.
                        """)
                        .foregroundStyle(HexTheme.textMuted)
                }
                .fixedSize(horizontal: false, vertical: true)

                PhoneticGreeting()
                    .padding(.vertical, short ? 0 : 8)

                typingActions
                Divider()
                VStack(alignment: .leading, spacing: 4) {
                    Button(action: setUpDictation) {
                        Label("Set up dictation", systemImage: "waveform")
                            .font(.headline)
                            .frame(minHeight: 44)
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("welcome.voice")
                    Text("Optional. Dictation uses the microphone and may download a speech model.")
                        .font(.subheadline)
                        .foregroundStyle(HexTheme.textMuted)
                }
            }
            .padding(.vertical, short ? 8 : 20)
            .padding(.horizontal, 8)
        }
        .foregroundStyle(HexTheme.textBase)
        .scrollBounceBehavior(.basedOnSize)
    }

    private var welcomeHeader: some View {
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8)) : AnyLayout(HStackLayout(spacing: 10))
        return layout {
            Label("ZvuKey", systemImage: "keyboard")
                .font(.title3.weight(.semibold))
            if !typeSize.isAccessibilitySize { Spacer() }
            OnboardingQuietButton(title: "Skip", action: skip)
        }
    }

    private var typingActions: some View {
        VStack(spacing: 12) {
            OnboardingPrimaryButton(title: "Start typing", action: startTyping)
                .accessibilityIdentifier("welcome.typing")
            if monitor.keyboardAdded != true {
                OnboardingSecondaryButton(title: "Open iOS Settings", icon: "keyboard") {
                    openSettings(openURL)
                }
                Text("Under Keyboards, turn on ZvuKey. You can leave Full Access off for typing.")
                    .font(.subheadline)
                    .foregroundStyle(HexTheme.textMuted)
                    .multilineTextAlignment(.center)
            } else {
                Label("Keyboard added", systemImage: "checkmark.circle.fill")
                    .foregroundStyle(HexTheme.success)
            }
        }
    }
}

struct PhoneticGreeting: View {
    var body: some View {
        VStack(spacing: 16) {
            Text(verbatim: "привет")
                .font(.system(.largeTitle, design: .rounded, weight: .semibold))
                .foregroundStyle(HexTheme.agentBlue)
            HStack(spacing: 6) {
                ForEach(Array(zip(Array("privet"), Array("привет"))), id: \.0) { key, hint in
                    Text(verbatim: String(key))
                        .font(.title2.weight(.medium))
                        .frame(maxWidth: .infinity, minHeight: 54)
                        .background(HexTheme.layer02, in: RoundedRectangle(cornerRadius: 10))
                        .overlay(alignment: .topTrailing) {
                            Text(verbatim: String(hint))
                                .font(.caption2)
                                .foregroundStyle(HexTheme.agentBlue)
                                .padding(5)
                        }
                }
            }
            .dynamicTypeSize(...DynamicTypeSize.xLarge)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("On the ЯШЕРТЫ phonetic layout, privet types привет.")
    }
}

struct KeyboardStartCard: View {
    @Environment(\.openURL) private var openURL
    let monitor: KeyboardSetupMonitor
    let setUpDictation: () -> Void

    var body: some View {
        SettingsCard {
            if monitor.keyboardAdded != true {
                Button { openSettings(openURL) } label: {
                    SettingsLinkLabel(
                        title: String(localized: "Add ZvuKey"),
                        detail: String(localized:
                            "Open Keyboards and turn on ZvuKey. Full Access is optional for typing."
                        ),
                        icon: "keyboard",
                        trailingIcon: "arrow.up.right"
                    )
                }
                .buttonStyle(.plain)
                SettingsDivider(leading: 50)
            }
            Button(action: setUpDictation) {
                SettingsLinkLabel(
                    title: String(localized: "Set up dictation"),
                    detail: String(localized: "Optional microphone and speech setup"),
                    icon: "waveform"
                )
            }
            .buttonStyle(.plain)
        }
    }
}

struct SpeechSetupPrompt: View {
    let prepare: () -> Void

    var body: some View {
        SettingsCard {
            Button(action: prepare) {
                SettingsLinkLabel(
                    title: String(localized: "Set up speech models"),
                    detail: String(localized: "May download a model. Typing works without it."),
                    icon: "waveform"
                )
            }
            .buttonStyle(.plain)
        }
    }
}
