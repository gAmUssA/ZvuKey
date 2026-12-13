import Foundation

/// The learned list already lives in the App Group. Only Apple Speech gets the
/// extra hints. Keep them out of preferences, formatting, bridge jobs and reports.
struct KeyboardSpeechHints {
    static let key = "experiments.keyboardSpeechHints"
    static let useLimit = 500
    private static let probeLimit = 1_000
    private let defaults: UserDefaults?

    init(defaults: UserDefaults? = KeyboardBridge.sharedDefaults) {
        self.defaults = defaults
    }

    var isEnabled: Bool {
        get { defaults?.bool(forKey: Self.key) == true }
        nonmutating set {
            defaults?.set(newValue, forKey: Self.key)
            if !newValue, let defaults {
                for key in defaults.dictionaryRepresentation().keys
                    where LearnedWordsStore.isScopedKey(key) && key.hasSuffix(".speechDays") {
                    defaults.removeObject(forKey: key)
                }
            }
        }
    }

    var active: Bool {
        let journal = TypingJournalSettings(defaults: defaults)
        return isEnabled && journal.isEnabled && !journal.isIncognito
    }

    /// At most one credit per day. A newly learned term gets a head start.
    /// Older installations with just a word list still rank by insertion order.
    struct Use: Codable, Sendable {
        let day: Int
        let credits: Double

        func score(on today: Int) -> Double {
            let age = max(0, Double(today) - Double(day))
            return min(64, max(0, credits)) * exp2(-age / 30)
        }
    }

    private static func uses(_ data: Data?) -> [String: Use] {
        guard let data, data.count <= LearnedWordsStore.maxBytes,
              let values = try? JSONDecoder().decode([String: Use].self, from: data),
              values.count <= useLimit else { return [:] }
        return values
    }

    /// Called only for a word already in the learned list, never for pending ones.
    func note(_ word: String, in list: String, today: Int, new: Bool, learned: Set<String>) {
        guard let defaults, active, learned.contains(word), Self.isSpokenWord(word) else { return }
        let key = list + ".speechDays"
        var counts = Self.uses(defaults.data(forKey: key))
        if !new, counts[word]?.day == today { return }
        counts = counts.filter { learned.contains($0.key) }
        if counts.count == Self.useLimit, counts[word] == nil,
           let least = counts.min(by: { ($0.value.score(on: today), $0.key) < ($1.value.score(on: today), $1.key) }) {
            counts.removeValue(forKey: least.key)
        }
        counts[word] = Use(day: today, credits: new ? 3 : (counts[word]?.score(on: today) ?? 0) + 1)
        if let encoded = try? JSONEncoder().encode(counts), encoded.count <= LearnedWordsStore.maxBytes {
            defaults.set(encoded, forKey: key)
        }
    }

    /// Decode and rank away from the keyboard and audio callbacks. The extension
    /// may already have the language's read-only word list mapped for typing.
    @MainActor
    func adding(to base: [String], language: String, eligible: Bool) async -> [String] {
        guard eligible, base.count < CustomVocabularySettings.maxTermCount, active,
              let defaults, !Task.isCancelled else { return base }
        let journal = TypingJournalSettings(defaults: defaults)
        let erased = journal.erasedAt
        let code = LanguageLearning.dictationCode(language) ?? language
        let list = journal.learnsPerLanguage ? LearnedWordsStore.key(for: code) : LearnedWordsStore.defaultsKey
        guard let data = defaults.data(forKey: list), data.count <= LearnedWordsStore.maxBytes else { return base }
        let counts = defaults.data(forKey: list + ".speechDays")
        let blocked = SuggestionBlockSettings(defaults: defaults).active
        let day = Int(Date().timeIntervalSince1970 / 86_400)
        let model = TypingDecoderModel.bundled(code)
        let result = await Task.detached(priority: .userInitiated) {
            guard let words = try? JSONDecoder().decode([String].self, from: data) else { return base }
            return Self.ranked(base: base, words: words, uses: Self.uses(counts), today: day, blocked: blocked,
                               known: { model?.index(of: $0) != nil })
        }.value
        guard !Task.isCancelled, active, erased == journal.erasedAt else { return base }
        return result
    }

    /// Only single words. Leave out handles, numbers, identifiers, laughter
    /// and stretched spellings. Keep pronounceable names from any script.
    static func isSpokenWord(_ word: String) -> Bool {
        guard word.utf8.count <= 128, AutocorrectEngine.hasOwnWordShape(word) else { return false }
        if word.wholeMatch(of: /(?:ha){2,}|(?:he){2,}|(?:hi){3,}|(?:ho){3,}|(?:ja){2,}|(?:je){2,}|(?:ji){3,}|(?:jo){3,}/) != nil { return false }
        return true
    }

    static func ranked(base: [String], words: [String], uses: [String: Use], today: Int,
                       blocked: SuggestionBlockList, known: (String) -> Bool) -> [String] {
        let room = CustomVocabularySettings.maxTermCount - base.count
        guard room > 0 else { return base }
        var seen = Set(base.map(VocabularySpelling.normalizedKey))
        var candidates: [(word: String, score: Double, order: Int)] = []
        // The scored words plus the newest unscored ones bound the sort,
        // including for a full 10,000-word store.
        var unscored = 0
        for (order, word) in words.suffix(LearnedWordsStore.maxWords).reversed().enumerated() {
            let use = uses[word]
            guard use != nil || unscored < probeLimit, isSpokenWord(word), !blocked.blocks(word),
                  seen.insert(VocabularySpelling.normalizedKey(word)).inserted else { continue }
            if use == nil { unscored += 1 }
            candidates.append((word, use?.score(on: today) ?? 0, order))
        }
        candidates.sort { $0.score == $1.score ? $0.order < $1.order : $0.score > $1.score }
        var rare: [String] = []
        var common: [String] = []
        for candidate in candidates.prefix(probeLimit) {
            if known(candidate.word) { common.append(candidate.word) }
            else { rare.append(candidate.word) }
            if rare.count == room { break }
        }
        return base + (rare + common).prefix(room)
    }
}
