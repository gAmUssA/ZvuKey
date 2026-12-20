import SwiftUI

struct PracticeSetup: View {
    @Environment(\.openURL) private var openURL
    @State private var saved = false
    @State private var saveFailed = false
    let practice: KeyboardPractice
    let monitor: KeyboardSetupMonitor

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                let symbol = monitor.keyboardAdded == true ? "checkmark.circle.fill" : "keyboard"
                Label(monitor.keyboardAdded == true ? "Keyboard added" : "Add ZvuKey to iOS", systemImage: symbol)
                    .font(.title2.bold())
                if monitor.keyboardAdded != true {
                    Text("Open Keyboards and turn on ZvuKey. You can leave Full Access off for typing.")
                    OnboardingSecondaryButton(title: "Open iOS Settings", icon: "arrow.up.right") {
                        openSettings(openURL)
                    }
                }
                let keyboard = FullKeyboardSettings()
                if !keyboard.isEnabled {
                    Text("The dictation bar is on. To type in other apps, choose Full in Keyboard.")
                        .font(.headline)
                }
                Text("In another app, touch and hold the globe key and choose ZvuKey.")
                    .foregroundStyle(HexTheme.textMuted)

                Divider()

                Text("Choose your layouts").font(.title2.bold())
                Text("""
                    Keep your current languages and add English, ЙЦУКЕН, Фонетика and Транслит. \
                    Slide across the space bar to switch.
                    """)
                PhoneticPicker(practice: practice)
                if saved {
                    Label("Layouts added", systemImage: "checkmark.circle.fill")
                        .foregroundStyle(HexTheme.success)
                } else {
                    OnboardingPrimaryButton(title: "Add layouts") {
                        practice.saveLayouts(automatic: automaticKeyboardLanguage())
                        saved = practice.hasLayouts
                        saveFailed = !saved
                    }
                    .accessibilityIdentifier("practice.save")
                    if saveFailed {
                        Text("Couldn’t save layouts. Check your settings in Keyboard → Languages.")
                            .foregroundStyle(HexTheme.danger)
                    }
                }
                Text("You can change these later in Keyboard → Languages.")
                    .font(.subheadline)
                    .foregroundStyle(HexTheme.textMuted)
                if !keyboard.swipeTyping {
                    Text("Swipe typing is off. Turn it on in Keyboard to use it in other apps.")
                }
            }
            .padding(20)
            .frame(maxWidth: 560)
        }
        .background(HexTheme.bgDeep)
        .navigationTitle("Use in apps")
        .onAppear { saved = practice.hasLayouts }
        .onChange(of: practice.layout) { _, _ in saved = practice.hasLayouts }
    }
}

/// Only a new insertion from ZvuKey's keyboard counts. Typing, paste and system
/// dictation have no ZvuKey insertion ID. Discard the field on leaving this lesson.
struct PracticeDictation: View {
    let practice: KeyboardPractice
    let monitor: KeyboardSetupMonitor
    let speechReady: Bool
    let setUpDictation: () -> Void
    @State private var words = ""
    @FocusState private var focused: Bool

    var body: some View {
        if AstraDictation().isEnabled {
            Text("Turn off remote dictation in Labs before trying the on-device lesson.")
        } else if !speechReady || monitor.keyboardAdded != true || monitor.microphone != .granted {
            Text("""
                Dictation needs a speech model, microphone permission and Full Access for ZvuKey. \
                You can skip this lesson.
                """)
            OnboardingPrimaryButton(title: "Set up dictation", action: setUpDictation)
        } else {
            Text("""
                Tap the field, choose ZvuKey with the globe key, then tap the ZvuKey symbol to start. \
                Tap again to stop.
                """)
            TextField("Dictate here", text: $words, axis: .vertical)
                .lineLimit(2...4)
                .padding(14)
                .background(HexTheme.layer02, in: RoundedRectangle(cornerRadius: 14))
                .focused($focused)
                .privacySensitive()
                .task(id: focused) {
                    guard focused else { return }
                    let bridge = KeyboardBridge()
                    let initialID = bridge.lastInsertedResultID
                    while !Task.isCancelled, !practice.matched {
                        practice.checkDictation(
                            startID: initialID, insertedID: bridge.lastInsertedResultID,
                            hasText: !words.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                        )
                        try? await Task.sleep(for: .milliseconds(250))
                    }
                }
            if !monitor.fullAccessOn {
                Text("For dictation, turn on Allow Full Access in iOS Settings → ZvuKey → Keyboards.")
            }
            if practice.matched {
                Label("Dictation received", systemImage: "checkmark.circle.fill")
                    .foregroundStyle(HexTheme.success)
            }
        }
    }
}
