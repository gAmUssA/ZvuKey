import Foundation

/// Re-spell a complete English utterance only when every Cyrillic word is accounted for.
/// Leave Latin words, punctuation and the surrounding document alone.
nonisolated struct EnglishDictationReview {
    private static let word = #"(?:[A-Za-z]+(?:['’][A-Za-z]+)?|[А-Яа-яЁё]+(?:-[А-Яа-яЁё]+|ment|ing)?)"#
    private static let sentence = #"\A\#(word)(?:,? \#(word)){2,39}[.!?]?\z"#

    private enum Source { case latin, pronunciation, ambiguous, contextual, unknown }

    private struct Word {
        let source: Source
        let mark: String
        var spelling: String
        var ending: String?

        init?(_ token: Substring, developerTerms: Bool, after preceding: [Word]) {
            guard token.count <= 40, let last = token.last else { return nil }
            mark = ",.!?".contains(last) ? String(last) : ""
            let word = String(token.dropLast(mark.count))
            guard word.first?.isASCII == false else {
                source = .latin
                spelling = word
                return
            }

            let key = word.lowercased()
            guard word.split(separator: " ").allSatisfy(Self.plainCase) else { return nil }
            if let english = EnglishPronunciations.words[key] {
                source = .pronunciation
                spelling = english
            } else if let english = EnglishPronunciations.ambiguous[key] {
                source = .ambiguous
                spelling = english
            } else if let term = RussianDictationReview.developerTerm(key) {
                guard developerTerms else { return nil }
                source = .pronunciation
                spelling = term
            } else {
                let tail = ["ment", "ing"].first { key.hasSuffix($0) }
                guard word == key, let match = Self.resolve(key, ending: tail, after: preceding) else { return nil }
                (source, spelling) = match
                ending = tail
            }
        }

        private static func resolve(_ key: String, ending: String?, after preceding: [Word]) -> (Source, String)? {
            if let phrase = afterAction(key, preceding) { return (.contextual, phrase) }
            guard (5 ... 18).contains(key.count) else { return nil }
            guard let tail = ending else { return (.unknown, key) }
            let stem = key.dropLast(tail.count)
            guard stem.count >= 4 else { return nil }
            let sound = String(stem) + (tail == "ment" ? "мент" : "инг")
            if let english = EnglishPronunciations.words[sound], english.hasSuffix(tail) {
                return (.contextual, english)
            }
            return (.unknown, sound)
        }

        /// Restrict a fused article or a misheard final consonant to a verb's direct object.
        private static func afterAction(_ key: String, _ preceding: [Word]) -> String? {
            let before = preceding.suffix(3).reversed().prefix { $0.mark.isEmpty }.map(\.key)
            guard let last = before.first else { return nil }
            if key == "линг", last == "the" {
                let verb = before.dropFirst().first
                if verb == "open" || verb == "share" || verb == "send" { return "link" }
                if verb == "me" || verb == "us", before.last == "send" { return "link" }
            }
            guard ["open", "send", "share", "check", "read", "download"].contains(last),
                  key.hasPrefix("зе") || key.hasPrefix("зэ"),
                  let noun = EnglishPronunciations.articleNouns[String(key.dropFirst(2))] else { return nil }
            return "the " + noun
        }

        private static func plainCase(_ word: Substring) -> Bool {
            let lower = word.lowercased()
            return word == lower || word == lower.prefix(1).uppercased() + lower.dropFirst()
        }

        var key: String { spelling.lowercased().replacingOccurrences(of: "’", with: "'") }
    }

    private let words: [Word]
    private let missing: Int?
    private let lowercase: Bool
    private let capitalize: Bool

    init?(_ text: String, options: RussianReviewOptions) {
        guard let style = options.englishSpelling, QuickFixChecker.fits(text),
              !QuickFixChecker.containsLiteral(text),
              text.range(of: Self.sentence, options: .regularExpression) != nil else { return nil }

        var tokens: [Word] = []
        var gap: Int?
        var contextual = false
        var remaining = text.split(separator: " ")[...]
        while var token = remaining.popFirst() {
            // GigaAM can split “гит хаб”. Match the existing two-word developer
            // terms before the individual words, even when the option is off.
            if token.first?.isASCII == false, let next = remaining.first, next.first?.isASCII == false {
                let pair = text[token.startIndex ..< next.endIndex]
                let name = pair.trimmingCharacters(in: .punctuationCharacters)
                if RussianDictationReview.developerTerm(name.lowercased()) != nil {
                    token = pair
                    remaining.removeFirst()
                }
            }
            guard let word = Word(token, developerTerms: options.developerTerms, after: tokens) else { return nil }
            if word.source == .unknown || word.source == .contextual {
                guard gap == nil, !contextual else { return nil }
                if word.source == .unknown { gap = tokens.count } else { contextual = true }
            }
            tokens.append(word)
        }
        let hasPronunciation = tokens.contains { $0.source == .pronunciation }
        guard hasPronunciation || gap != nil || contextual else { return nil }
        let cues = tokens.filter { hasPronunciation || $0.source == .latin }.map(\.key)
        // “Вот он” sounds like “what on”. Two ambiguous Russian words cannot
        // establish English context, even beside a loanword such as “митинг”.
        guard Self.contextWords.intersection(cues).count >= 2,
              tokens.contains(where: { $0.source != .ambiguous && Self.contextWords.contains($0.key) })
        else { return nil }
        words = tokens
        missing = gap
        lowercase = style == .lowercase
        capitalize = options.capitalize
    }

    func checkedSuggestion() async -> String? {
        guard let missing else { return suggestion() }
        guard let russian = await RussianSpelling.bundled(), !russian.contains(words[missing].key),
              !Task.isCancelled, let english = await TypingDecoderModel.bundled("en") else { return nil }
        return suggestion(english: english)
    }

    func suggestion() -> String? { missing == nil ? suggestion(english: nil) : nil }

    private func suggestion(english: TypingDecoderModel?) -> String? {
        var tokens = words
        if let gap = missing {
            let before = gap > 0 && words[gap - 1].mark.isEmpty ? words[gap - 1].key : nil
            let after = gap + 1 < words.count && words[gap].mark.isEmpty ? words[gap + 1].key : nil
            guard let english,
                  let match = EnglishSoundMatch.spelling(words[gap].key, before: before, after: after, in: english),
                  words[gap].ending.map({ match.hasSuffix($0) }) ?? true
            else { return nil }
            tokens[gap].spelling = match
        }

        guard Self.hasClearDurations(in: tokens) else { return nil }
        let proposal = tokens.enumerated().map { index, word in
            var spelling = word.spelling
            if word.source != .latin {
                if lowercase {
                    spelling = spelling.lowercased()
                } else if index == 0, capitalize {
                    spelling = spelling.prefix(1).uppercased() + spelling.dropFirst()
                }
            }
            return spelling + word.mark
        }.joined(separator: " ")
        return QuickFixChecker.fits(proposal) ? proposal : nil
    }

    /// A recognizer may merge "there in" into "the". Require an explicit time
    /// relation before offering a spoken duration. Never supply the missing words.
    private static func hasClearDurations(in tokens: [Word]) -> Bool {
        for (index, token) in tokens.enumerated() where token.source != .latin {
            guard ["seconds", "minute", "minutes", "hours"].contains(token.key) else { continue }
            guard index >= 2, tokens[index - 2].mark.isEmpty, tokens[index - 1].mark.isEmpty,
                  ["in", "for", "within", "after", "before", "about"].contains(tokens[index - 2].key),
                  ["a", "one", "two", "three", "four", "five", "ten"].contains(tokens[index - 1].key)
            else { return false }
        }
        return true
    }

    /// Count distinct English sentence cues, whether Latin or recovered. A name,
    /// repeated word or list of technical terms is insufficient evidence.
    private static let contextWords: Set<String> = [
        "i", "i'm", "i'll", "i've", "we", "we're", "you", "you're", "he", "she", "they", "it", "it's",
        "me", "us", "him", "them", "my", "our", "your", "his", "her", "their", "name", "a", "an", "the", "this", "that",
        "these", "those", "all", "everything", "something", "am", "is", "are", "was", "were", "be", "can", "could",
        "will", "would", "should", "have", "has", "do", "does", "did", "don't", "not", "need", "want", "love",
        "how", "what", "where", "which", "when", "who", "why", "and", "or", "but", "if", "for", "to", "by",
        "with", "in", "on", "from", "at", "about", "let", "let's", "please", "thanks", "thank", "hello",
        "send", "call", "check", "help", "open", "see", "get", "make", "give", "tell", "now", "today", "tomorrow"
    ]
}
