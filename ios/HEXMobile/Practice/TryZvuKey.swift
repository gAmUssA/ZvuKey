import SwiftUI

private extension PracticeLesson {
    var title: LocalizedStringKey {
        switch self {
        case .phonetic: "Phonetic typing"
        case .combinations: "Combine letters"
        case .phrase: "Write a phrase"
        case .swipe: "Swipe a word"
        case .languages: "Switch languages"
        case .flicks: "Type symbols"
        case .dictation: "Dictation (optional)"
        }
    }

    var instruction: LocalizedStringKey {
        switch self {
        case .phonetic: "Tap the Cyrillic letters below. Switch layouts to see where в moves."
        case .combinations: "On Транслит, letters work together. Watch sh become ш and shch become щ."
        case .phrase: "Stay on Транслит. Use ya for я and lyu for лю. Include both spaces."
        case .swipe: "Start on s and slide through h, k, o, l and a without lifting your finger."
        case .languages: "Slide left or right across the space bar to switch to English. A long press moves the cursor."
        case .flicks: "Show or hide hints in Keyboard → Placement."
        case .dictation: "Try a short sentence with ZvuKey’s on-device speech recognition."
        }
    }
}

struct TryZvuKey: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.verticalSizeClass) private var verticalSize
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOver
    let practice: KeyboardPractice
    @State private var showActivation = false
    let monitor: KeyboardSetupMonitor
    let speechReady: Bool
    let setUpDictation: () -> Void

    private var compact: Bool { verticalSize == .compact }
    private var lesson: PracticeLesson { practice.lesson }

    var body: some View {
        NavigationStack {
            GeometryReader { geometry in
                let across = compact && geometry.size.width >= 600 && practice.showsKeys
                let short = geometry.size.height < 640 || practice.showsNumberRow
                let layout = across ? AnyLayout(HStackLayout(spacing: 0)) : AnyLayout(VStackLayout(spacing: 0))
                layout {
                    ScrollView {
                        VStack(alignment: .leading, spacing: short ? 10 : lesson == .flicks ? 12 : 20) {
                            lessonControls
                            instruction
                        }
                        .padding(.horizontal, across ? 12 : 20)
                        .padding(.vertical, short ? 4 : 14)
                        .frame(maxWidth: 560)
                    }
                    .frame(width: across ? geometry.size.width * 0.4 : nil)
                    .id(lesson)
                    .scrollBounceBehavior(.basedOnSize)
                    if practice.showsKeys {
                        practiceKeyboard
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .background(HexTheme.bgDeep)
            .navigationTitle("Try ZvuKey")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Done") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button { showActivation = true } label: {
                        if typeSize.isAccessibilitySize {
                            Label("Use in apps", systemImage: "keyboard").labelStyle(.iconOnly)
                        } else {
                            Text("Use in apps")
                        }
                    }
                    .accessibilityIdentifier("practice.setup")
                }
            }
            .navigationDestination(isPresented: $showActivation) {
                PracticeSetup(practice: practice, monitor: monitor)
                    .toolbar {
                        ToolbarItem(placement: .confirmationAction) {
                            Button("Done") { dismiss() }
                        }
                    }
            }
        }
        .onChange(of: voiceOver, initial: true) { _, enabled in practice.setVoiceOver(enabled) }
        .tint(HexTheme.agentBlue)
        .preferredColorScheme(.dark)
    }

    private var lessonControls: some View {
        let controls = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 6)) : AnyLayout(HStackLayout())
        return controls {
            Menu {
                ForEach(PracticeLesson.allCases, id: \.self) { item in
                    Button { practice.start(item) } label: {
                        let checked = practice.completed.contains(item)
                        Label(item.title, systemImage: checked ? "checkmark.circle.fill" : "circle")
                    }
                }
            } label: {
                let steps = PracticeLesson.allCases
                let number = (steps.firstIndex(of: lesson) ?? 0) + 1
                HStack(spacing: 6) {
                    Text("Lesson \(number) of \(steps.count)")
                    Image(systemName: "chevron.down").font(.caption.weight(.bold))
                }
                .frame(minHeight: 44)
            }
            .accessibilityIdentifier("practice.lessons")

            if !typeSize.isAccessibilitySize { Spacer() }
            Button(action: advance) {
                HStack {
                    if practice.matched {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundStyle(HexTheme.success)
                            .accessibilityLabel("Completed")
                    }
                    Text(lesson == .dictation ? "Finish" : practice.matched ? "Next" : "Skip")
                    Image(systemName: "chevron.right").font(.caption.weight(.bold))
                }
                .frame(minHeight: 44)
            }
            .accessibilityIdentifier("practice.next")
        }
        .font(.subheadline.weight(.semibold))
    }

    private func advance() {
        if let next = PracticeLesson.allCases.drop(while: { $0 != lesson }).dropFirst().first {
            practice.start(next)
        } else if practice.needsSetup(keyboardAdded: monitor.keyboardAdded) {
            showActivation = true
        } else {
            dismiss()
        }
    }

    @ViewBuilder
    private var instruction: some View {
        Text(lesson.title)
            .font(.title.bold())
            .accessibilityAddTraits(.isHeader)
        if lesson == .phonetic {
            PhoneticPicker(practice: practice)
        }
        if let example = lesson.example {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 12) {
                    if let input = example.input {
                        Text(verbatim: input)
                        Image(systemName: "arrow.right").font(.body)
                    }
                    Text(verbatim: example.output).foregroundStyle(HexTheme.agentBlue)
                }
                .fixedSize(horizontal: true, vertical: false)
                VStack(alignment: .leading, spacing: 4) {
                    if let input = example.input { Text(verbatim: input) }
                    Text(verbatim: example.output).foregroundStyle(HexTheme.agentBlue)
                }
            }
            .font(.system(.title2, design: .rounded, weight: .semibold))
            .accessibilityElement(children: .combine)
        } else if lesson == .languages {
            Label(practice.language.displayName, systemImage: "arrow.left.and.right")
                .font(.title2.weight(.medium))
                .foregroundStyle(HexTheme.agentBlue)
        }
        if lesson == .flicks {
            PracticeFlickView(practice: practice, instruction: lesson.instruction)
        } else if lesson == .swipe && practice.swipeModel == nil {
            Text("The Russian swipe dictionary is missing. Skip this lesson and report the problem from Home.")
        } else {
            Text(lesson.instruction)
                .foregroundStyle(HexTheme.textMuted)
                .fixedSize(horizontal: false, vertical: true)
        }
        if lesson == .dictation {
            PracticeDictation(
                practice: practice, monitor: monitor, speechReady: speechReady,
                setUpDictation: setUpDictation
            )
        } else if lesson == .phonetic {
            Text("Practice stays here. Choose Use in apps to add these layouts to your keyboard.")
                .font(.subheadline)
                .foregroundStyle(HexTheme.textMuted)
        } else if lesson == .swipe && !practice.alternatives.isEmpty {
            HStack {
                let slots = practice.alternativeSlots
                ForEach(slots.indices, id: \.self) { index in
                    if let alternate = slots[index] {
                        Button(alternate) { practice.engine.replaceSwipedWord(with: alternate) }
                            .frame(maxWidth: .infinity, minHeight: 44)
                    } else {
                        Spacer().frame(maxWidth: .infinity)
                    }
                }
            }
            .background(HexTheme.layer01, in: RoundedRectangle(cornerRadius: 12))
        }
    }

    private var practiceKeyboard: some View {
        let orientation: KeyboardOrientation = compact ? .landscape : .portrait
        return PracticeKeyboardView(practice: practice, orientation: orientation)
            .frame(height: KeyboardLayout.height(for: orientation, numberRow: practice.showsNumberRow))
            .overlay(alignment: .top) {
                HStack {
                    if practice.matched, practice.symbolPreview == nil {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundStyle(HexTheme.success)
                            .accessibilityLabel("Completed")
                    }
                    if let symbol = practice.symbolPreview {
                        Text("Lift to type “\(symbol)”")
                            .foregroundStyle(HexTheme.agentBlue)
                            .minimumScaleFactor(0.75)
                            .accessibilityIdentifier("practice.symbol.preview")
                    } else if practice.text.isEmpty {
                        Text(lesson == .languages ? practice.language.displayName : String(localized: "Try it here"))
                            .foregroundStyle(HexTheme.textMuted)
                    } else {
                        Text(verbatim: practice.text)
                            .truncationMode(.head)
                            .privacySensitive()
                    }
                    Spacer()
                    Button { practice.start(lesson) } label: {
                        Image(systemName: "arrow.counterclockwise")
                            .frame(width: 44, height: 44)
                    }
                    .accessibilityLabel("Try again")
                }
                .padding(.leading, 18)
                .padding(.trailing, 6)
                .font(.title3.weight(.medium))
                .lineLimit(1)
                .dynamicTypeSize(...DynamicTypeSize.xxLarge)
            }
            .padding(.bottom, 4)
            .background(HexTheme.layer01)
            .frame(maxWidth: 600)
    }
}

struct PhoneticPicker: View {
    let practice: KeyboardPractice

    var body: some View {
        Picker("Phonetic layout", selection: Binding(
            get: { practice.layout },
            set: practice.selectLayout
        )) {
            ForEach(KeyboardLanguage.russianPhonetic.letterLayouts, id: \.self) { layout in
                Text(verbatim: KeyboardLanguage.russianPhonetic.layoutName(layout)).tag(layout)
            }
        }
        .pickerStyle(.segmented)
    }
}
