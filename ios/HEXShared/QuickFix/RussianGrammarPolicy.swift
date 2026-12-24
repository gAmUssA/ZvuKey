import Foundation

/// Give the pack the same sentence shape for a chat draft and for printed text.
/// Keep the inferred capital and period out of the preview and the host field.
nonisolated struct RussianMessage {
    let sentence: RussianSentence
    private let lowercaseStart: Bool
    private let omittedPeriod: Bool

    init?(_ text: String) {
        guard let first = text.first, let last = text.last else { return nil }
        lowercaseStart = first.isLowercase
        omittedPeriod = last.isLetter
        var line = first.uppercased() + text.dropFirst()
        if omittedPeriod { line.append(".") }
        guard let sentence = RussianSentence(line) else { return nil }
        self.sentence = sentence
    }

    func restoringStyle(in correction: String) -> String {
        var text = correction
        if omittedPeriod, text.last == "." { text.removeLast() }
        if lowercaseStart { text = text.prefix(1).lowercased() + text.dropFirst() }
        return text
    }
}

/// The tagger receives one plain sentence. Keeping punctuation as separate tokens lets
/// us reject edits to it without normalizing the writer's text.
nonisolated struct RussianSentence: Equatable {
    let tokens: [String]

    init?(_ text: String) {
        guard QuickFixChecker.fits(text), !RussianSpelling.hasRun(text.lowercased()),
              text.range(of: #"\A[А-ЯЁ][а-яё]*(?:,? [а-яё]+)+[.!?]\z"#, options: .regularExpression) != nil
        else { return nil }
        var pieces: [String] = []
        for part in text.split(separator: " ") {
            guard part.count <= 40, let last = part.last else { return nil }
            if last.isPunctuation {
                pieces.append(String(part.dropLast()))
                pieces.append(String(last))
            } else {
                pieces.append(String(part))
            }
        }
        tokens = pieces
    }

    private init(tokens: [String]) {
        self.tokens = tokens
    }

    var text: String {
        tokens.reduce(into: "") { line, token in
            if !line.isEmpty && token.first?.isPunctuation != true { line += " " }
            line += token
        }
    }

    func replacing(_ index: Int, with word: String) -> Self {
        var result = tokens
        result[index] = word
        return Self(tokens: result)
    }
}

nonisolated struct RussianGrammarPolicy {
    let forms: RussianTable

    private static let protected: Set<String> = [
        "я", "ты", "он", "она", "оно", "мы", "вы", "они", "мне", "меня", "ему", "ей", "нам", "им", "нас",
        "его", "её", "ее", "их", "себя", "вам", "вас", "мой", "наш", "твой", "это", "не", "ни", "нет",
        "нельзя", "никогда", "никто", "без", "чтобы", "что", "бы", "но", "и", "как", "все", "всё", "из",
        "или", "да", "на", "у", "об", "от", "когда"
    ]
    private static let takesInfinitive: Set<String> = [
        "хочу", "хочет", "хотим", "хотите", "должен", "нужно", "надо", "будем", "умеет", "умею",
        "пора", "решил", "можно", "могу", "может"
    ]

    private func facts(_ word: String) -> Set<String> {
        Set((forms[word] ?? "").split(separator: "|").map(String.init))
    }

    /// A matching fact includes the lemma and a part of speech. For finite verbs it also
    /// includes tense and mood, for nouns the number. Never infer the writer's gender.
    private func related(_ old: String, _ new: String, after previous: String, subject: String) -> Bool {
        guard !Self.protected.contains(old), !Self.protected.contains(new),
              old.replacingOccurrences(of: "ё", with: "е") != new.replacingOccurrences(of: "ё", with: "е")
        else { return false }
        let before = facts(old)
        let after = facts(new)
        if ["Я", "Ты"].contains(subject) && after.contains(where: { $0.hasPrefix("past-") }) { return false }
        for fact in before.intersection(after) where fact.contains(":") {
            // «книги» may be plural or genitive singular. A shared singular analysis
            // alone would let the tagger turn «читаю книги» into «читаю книгу».
            if fact.hasPrefix("noun-") {
                let nounForms = before.filter { $0.hasPrefix("noun-") }
                if !nounForms.isSubset(of: after) { continue }
            }
            return true
        }
        guard Self.takesInfinitive.contains(previous.lowercased()) else { return false }
        let infinitive = "INFN:"
        for fact in after where fact.hasPrefix(infinitive) {
            let lemma = fact.dropFirst(infinitive.count)
            if before.contains(where: { $0.hasSuffix("-indc:" + lemma) }) { return true }
        }
        return false
    }

    func accepts(_ candidate: RussianSentence, for original: RussianSentence) -> Bool {
        let before = original.tokens
        let after = candidate.tokens
        guard before.count == after.count, before[0] == after[0],
              RussianSentence(candidate.text) == candidate else { return false }
        var changed = 0
        for index in before.indices.dropFirst() where before[index] != after[index] {
            changed += 1
            guard changed <= 2, related(
                before[index], after[index], after: before[index - 1], subject: before[0]
            ) else { return false }
        }
        return changed > 0
    }

    private static let timeWords: Set<String> = ["уже", "вчера", "сегодня", "завтра", "недавно"]

    // Accept one time expression before the verb or after its object.
    // Keeping the original indices also preserves the pronoun and punctuation.
    private func verbIndex(in words: [String]) -> Int? {
        guard let subject = words.first, ["Я", "Ты", "Он", "Она", "Мы", "Они", "Вы"].contains(subject) else {
            return nil
        }
        switch words.count {
        case 5: return 1
        case 6 where Self.timeWords.contains(words[1]): return 2
        case 6 where Self.timeWords.contains(words[4]): return 1
        case 7 where words[1] == "только" && words[2] == "что": return 3
        default: return nil
        }
    }

    /// Require a transitive verb, a feminine adjective and an inanimate feminine noun.
    func directObject(_ sentence: RussianSentence) -> String? {
        let words = sentence.tokens
        guard let verb = verbIndex(in: words), facts(words[verb]).contains("transitive"),
              let adjective = objectForm(words[verb + 1], prefix: "adjective="),
              let noun = objectForm(words[verb + 2], prefix: "noun=") else { return nil }
        let proposal = sentence.replacing(verb + 1, with: adjective).replacing(verb + 2, with: noun)
        return accepts(proposal, for: sentence) ? proposal.text : nil
    }

    private func objectForm(_ word: String, prefix: String) -> String? {
        let matches = facts(word).filter { $0.hasPrefix(prefix) }
        guard matches.count == 1, let form = matches.first else { return nil }
        return String(form.dropFirst(prefix.count))
    }

    func spelling(_ sentence: RussianSentence, using spelling: RussianSpelling) -> String? {
        var change: String?
        for (index, token) in sentence.tokens.enumerated() {
            guard !Task.isCancelled else { return nil }
            guard let key = RussianSpelling.word(in: token), key.count >= 5,
                  !spelling.contains(key), forms[key] == nil else { continue }
            // A number can call for a different case. Leave ambiguous typos to word review.
            if index > 0, ["два", "две", "три", "четыре"].contains(sentence.tokens[index - 1].lowercased()) {
                return nil
            }
            let ranked = spelling.ranked(key)
            guard let best = ranked.first, best.score <= RussianSpelling.maximumLeadCost,
                  ranked.count == 1 || ranked[1].score - best.score >= 9,
                  let analysis = forms[best.word], analysis != "-" else { continue }
            guard change == nil else { return nil }
            let word = index == 0 ? best.word.capitalized : best.word
            let candidate = sentence.replacing(index, with: word).text
            if QuickFixChecker.fits(candidate) { change = candidate }
        }
        return change
    }
}
