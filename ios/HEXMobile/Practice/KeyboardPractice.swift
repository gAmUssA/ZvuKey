import Observation
import UIKit

enum PracticeLesson: String, CaseIterable {
    case phonetic, combinations, phrase, swipe, languages, flicks, dictation

    var language: KeyboardLanguage {
        switch self {
        case .phonetic: .russianPhonetic
        case .combinations, .phrase, .swipe: .russianTranslit
        case .languages, .dictation: .russian
        case .flicks: .english
        }
    }

    var example: (input: String?, output: String)? {
        switch self {
        case .phonetic: (nil, "привет")
        case .combinations: ("shchuka", "щука")
        case .phrase: ("ya lyublyu tebya", "я люблю тебя")
        case .swipe: ("shkola", "школа")
        case .languages, .flicks, .dictation: nil
        }
    }
}

/// A document that lives only for this lesson. No proxy, journal, shared dictionary or pasteboard.
@MainActor
private final class PracticeField: KeyboardSymbolTarget {
    var onSymbol: ((KeyboardKey, String, KeyboardSymbolGesture) -> Void)?
    var before = ""
    var after = ""
    var documentContextBeforeInput: String? { before }
    var documentContextAfterInput: String? { after }
    var hasText: Bool { !before.isEmpty || !after.isEmpty }
    var autocapitalizationType: UITextAutocapitalizationType? { UITextAutocapitalizationType.none }
    var autocorrectionType: UITextAutocorrectionType? { .no }
    var keyboardType: UIKeyboardType? { .default }
    var returnKeyType: UIReturnKeyType? { .default }
    var keyboardAppearance: UIKeyboardAppearance? { .dark }
    var smartQuotesType: UITextSmartQuotesType? { .no }
    var smartDashesType: UITextSmartDashesType? { .no }

    func didTypeSymbol(_ key: KeyboardKey, symbol: String, using gesture: KeyboardSymbolGesture) {
        onSymbol?(key, symbol, gesture)
    }

    func insertText(_ text: String) {
        before.append(text)
    }

    func deleteBackward() {
        _ = before.popLast()
    }

    func adjustTextPosition(byCharacterOffset offset: Int) {
        let text = before + after
        let index = min(text.count, max(0, before.count + offset))
        before = String(text.prefix(index))
        after = String(text.dropFirst(index))
    }
}

/// The tutorial owns a separate instance of the keyboard's engine. Only an explicit
/// tap on the setup page can change the layouts used outside the app.
@MainActor
@Observable
final class KeyboardPractice {
    let engine: FullKeyboardEngine
    private let field = PracticeField()
    private let settings: LanguageSettings
    let keyHintsOnLeft: Bool
    let showEnglishCornerHints: Bool
    let keyFlicks: Bool
    private let numberRow: Bool
    private(set) var voiceOver = false
    private(set) var flickExample: PracticeFlickExample?
    private(set) var symbolPreview: String?
    private(set) var symbolGestures: Set<KeyboardSymbolGesture> = []
    let wordSuggestionPlacement: WordSuggestionPlacement
    private(set) var lesson: PracticeLesson = .phonetic
    private(set) var layout: KeyboardLetterLayout
    private(set) var language: KeyboardLanguage = .russianPhonetic
    private(set) var text = ""
    private(set) var completed: Set<PracticeLesson> = []
    private(set) var matched = false
    private(set) var alternatives: [String] = []
    private(set) var swipeModel: TypingDecoderModel?

    init(
        settings: LanguageSettings = LanguageSettings(), keyboard: FullKeyboardSettings = FullKeyboardSettings(),
        startingAt lesson: PracticeLesson = .phonetic
    ) {
        self.settings = settings
        keyHintsOnLeft = keyboard.keyHintsOnLeft
        showEnglishCornerHints = keyboard.showEnglishCornerHints
        keyFlicks = keyboard.keyFlicks
        numberRow = keyboard.numberRow
        wordSuggestionPlacement = keyboard.wordSuggestionPlacement
        layout = settings.letterLayout(for: .russianPhonetic)
        let corrections = AutocorrectEngine(learnedWords: LearnedWordsStore(defaults: nil))
        corrections.isEnabled = false
        engine = FullKeyboardEngine(target: field, autocorrect: corrections)
        engine.incognito = true
        engine.autoCapitalizes = false
        engine.flicksHints = keyFlicks
        field.onSymbol = { [weak self] key, symbol, gesture in
            guard let self, let example = flickExample,
                  key.character == example.letter, symbol == example.symbol else { return }
            symbolGestures.insert(gesture)
            finishLesson()
        }
        engine.onEdit = { [weak self] in self?.edited() }
        engine.onLanguageSwipe = { [weak self] _ in self?.switchLanguage() }
        start(lesson)
    }

    var alternativeSlots: [String?] {
        guard wordSuggestionPlacement != .automatic else { return alternatives }
        var slots = [String?](repeating: nil, count: 3)
        for (rank, word) in alternatives.enumerated() {
            slots[wordSuggestionPlacement.slot(forRank: rank)] = word
        }
        return slots
    }

    var showsNumberRow: Bool { lesson == .flicks && numberRow }
    var showsKeys: Bool {
        if lesson == .flicks { return !voiceOver && (language == .english || keyFlicks) }
        return lesson != .dictation
    }

    func start(_ next: PracticeLesson) {
        let keepLanguage = next == .flicks && lesson == .flicks
        lesson = next
        resetField(in: keepLanguage ? language : next.language)
    }

    private func resetField(in selection: KeyboardLanguage) {
        engine.cancelAllTouches()
        matched = false
        symbolPreview = nil
        symbolGestures.removeAll()
        language = selection
        field.before = ""
        field.after = ""
        text = ""
        alternatives = []
        engine.language = language
        engine.switchesLanguage = lesson == .languages
        engine.letterLayout = lesson == .phonetic ? layout : nil
        engine.showsNumberRow = showsNumberRow
        engine.configureForField()
        flickExample = lesson == .flicks ? PracticeFlickExample(layout: engine.layout, language: language) : nil
        swipeModel = lesson == .swipe ? FullKeyboardSettings(defaults: nil).swipeModel(for: language) : nil
        // The two phonetic maps share a size and space label, so UIKit may reuse the old drawing.
        engine.onChange?()
    }

    func selectFlickLanguage(_ selection: KeyboardLanguage) {
        guard lesson == .flicks, selection != language, selection == .english || selection == .russian else { return }
        resetField(in: selection)
    }

    func setVoiceOver(_ enabled: Bool) {
        guard enabled != voiceOver else { return }
        engine.cancelAllTouches()
        voiceOver = enabled
        engine.flicksHints = keyFlicks && !enabled
    }

    func updateSymbolPreview() {
        guard lesson == .flicks else { return }
        let selected = engine.activeAccentMenu?.selectedOption ?? engine.flickPreview
        if selected != symbolPreview { symbolPreview = selected }
    }

    func insertFlickExample() {
        guard let flickExample else { return }
        engine.cancelAllTouches()
        engine.typeSecondary(flickExample.symbol, source: "practice")
        finishLesson()
    }

    func selectLayout(_ selection: KeyboardLetterLayout) {
        guard layout != selection else { return }
        layout = selection
        if lesson == .phonetic { start(.phonetic) }
    }

    private func edited() {
        text = field.before + field.after
        alternatives = Array((engine.swipedWord?.alternatives ?? []).prefix(3))
        guard lesson != .languages, lesson != .flicks else { return }
        matched = false
        guard let goal = lesson.example?.output,
              text.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() == goal else { return }
        if lesson == .swipe, engine.swipedWord?.word.lowercased() != goal { return }
        finishLesson()
    }

    func switchLanguage() {
        guard lesson == .languages else { return }
        language = language == .english ? .russian : .english
        engine.language = language
        alternatives = []
        if language == .english { finishLesson() }
    }

    func checkDictation(startID: String?, insertedID: String?, hasText: Bool) {
        guard lesson == .dictation, hasText, let insertedID, startID != insertedID else { return }
        finishLesson()
    }

    private func finishLesson() {
        matched = true
        completed.insert(lesson)
    }

    static let featured: [KeyboardLanguage] = [.english, .russian, .russianPhonetic, .russianTranslit]

    var hasLayouts: Bool {
        let current = settings.keyboardLanguages
        return Self.featured.allSatisfy(current.contains) && settings.letterLayout(for: .russianPhonetic) == layout
    }

    func needsSetup(keyboardAdded: Bool?, keyboard: FullKeyboardSettings = FullKeyboardSettings()) -> Bool {
        keyboardAdded != true || !keyboard.isEnabled || !hasLayouts
    }

    func saveLayouts(automatic: KeyboardLanguage) {
        let previous = settings.keyboardLanguages
        // Same rule as Keyboard › Languages. Preserve the automatic language and the order of existing choices.
        let keep = previous.isEmpty ? [automatic] : previous
        settings.keyboardLanguages = keep + Self.featured.filter { !keep.contains($0) }
        settings.setLetterLayout(layout, for: .russianPhonetic)
    }
}
