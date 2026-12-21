import UIKit

/// A manual lookup. Keep the mapping owned by the swipe decoder and the candidate list
/// local to this request. No history, learned words or automatic replacements.
nonisolated struct RussianSpelling {
    let vocabulary: TypingDecoderModel
    // Below roughly one occurrence per million, a near neighbour is often an
    // unrelated inflection or a name. Show rarer options only beside a strong match.
    static let maximumLeadCost = 112

    static func bundled() async -> Self? {
        guard let model = await TypingDecoderModel.bundled("ru-swipe") else { return nil }
        return Self(vocabulary: model)
    }

    static func word(in text: String) -> String? {
        let word = ".!?,".contains(text.last ?? " ") ? text.dropLast() : text[...]
        guard (4...22).contains(word.count), word.dropFirst().allSatisfy(\.isLowercase) else { return nil }
        let key = word.lowercased()
        guard key.allSatisfy(alphabet.contains), !hasRun(key) else { return nil }
        return key
    }

    static func hasRun(_ text: String) -> Bool {
        var last: Character?
        var count = 0
        for letter in text {
            count = letter == last ? count + 1 : 1
            if count >= 3 { return true }
            last = letter
        }
        return false
    }

    func contains(_ word: String) -> Bool {
        vocabulary.index(of: word) != nil
    }

    func suggestions(for word: String, in text: String) async -> [String] {
        guard !contains(word), !Task.isCancelled else { return [] }
        let system = await Self.systemReview(word)
        guard !system.recognized else { return [] }
        let scores = ranked(word)
        if let best = scores.first, best.score > Self.maximumLeadCost { return [] }
        let local = scores.prefix(3).filter { $0.score <= 144 }.map(\.word)
        let native = system.guesses.filter { suggestion in
            let key = suggestion.lowercased()
            guard word != key, let index = vocabulary.index(of: key) else { return false }
            if word.count == 4 { return local.contains(key) }
            return !local.isEmpty || vocabulary.unigramCost(index) <= 13
        }
        var choices: [String] = []
        // Keep a place for each source even when the first guesses disagree.
        for candidate in local.prefix(1) + native.prefix(1) + local.dropFirst() + native.dropFirst() {
            let lower = candidate.lowercased()
            let proper = lower.capitalized
            let keepCap = native.contains(proper) && !native.contains(lower)
            let display = text.first?.isUppercase == true || keepCap ? proper : lower
            guard !choices.contains(display) else { continue }
            choices.append(display)
            if choices.count == 3 { break }
        }
        let suffix = text.dropFirst(word.count)
        return choices.map { $0 + suffix }
    }

    @MainActor
    private static func systemReview(_ word: String) -> (recognized: Bool, guesses: [String]) {
        let languages = UITextChecker.availableLanguages
        guard !Task.isCancelled, let locale = KeyboardLanguage.russian.spellCheckCandidates.first(where: {
            languages.contains($0)
        }) else { return (false, []) }
        let checker = SystemTextChecker(language: locale)
        // An unavailable iOS dictionary can report every word as valid.
        guard !checker.isWordValid("ъщцфгш") else { return (false, []) }
        if checker.isWordValid(word) { return (true, []) }
        return (false, Array(checker.guesses(for: word).prefix(8)))
    }

    private static let alphabet = Array("абвгдеёжзийклмнопрстуфхцчшщъыьэюя")
    private static let confusions = [
        "ао", "ие", "её", "ий", "ыи", "ая", "яе", "ёо", "жш", "гк", "дт", "бп", "фв", "сз", "чщ", "ъь"
    ]
    private static let unstressed: [Character: Character] = ["а": "о", "о": "а", "е": "и", "и": "е"]

    // Silent consonants (поздно, солнце) and сч pronounced like щ.
    private static let clusters = ["сн": "стн", "зн": "здн", "нц": "лнц", "рц": "рдц", "щ": "сч"]

    private static func expandClusters(in word: String, offer: ([Character], Int) -> Void) {
        for (sound, spelling) in clusters {
            for range in word.ranges(of: sound) {
                offer(Array(word.replacingCharacters(in: range, with: spelling)), 4)
            }
        }
    }

    /// One keyboard edit, a common cluster or two unstressed vowels. Score in the swipe vocabulary's
    /// stored units (eight per nat). Enumerate candidates instead of scanning 170k words.
    func ranked(_ word: String) -> [(word: String, score: Int)] {
        guard (4...22).contains(word.count), !contains(word), !Self.hasRun(word) else { return [] }
        var scores: [String: Int] = [:]
        func offer(_ candidate: [Character], penalty: Int) {
            // Very short fragments are common in chat. Require a plausible substitution
            // or transposition instead of completing or shortening them.
            if word.count == 4, candidate.count != 4 || penalty > 2 { return }
            let string = String(candidate)
            guard let index = vocabulary.index(of: string) else { return }
            let score = Int(vocabulary.unigramCost(index) * 8) + penalty
            // Even a weak neighbour matters. It distinguishes uncertain edits from
            // a word where only the system checker can offer a candidate.
            scores[string] = min(scores[string] ?? .max, score)
        }

        let letters = Array(word)
        Self.expandClusters(in: word, offer: offer)
        for index in letters.indices {
            guard !Task.isCancelled else { return [] }
            let letter = letters[index]
            let doubled = (index > 0 && letters[index - 1] == letter)
                || (index + 1 < letters.count && letters[index + 1] == letter)
            var shorter = letters
            shorter.remove(at: index)
            offer(shorter, penalty: doubled ? 0 : 20)
            if index + 1 < letters.count {
                var swapped = letters
                swapped.swapAt(index, index + 1)
                offer(swapped, penalty: 2)
            }
            let similar = Self.confusions.filter { $0.contains(letter) }
            for other in Self.alphabet where other != letter {
                var replaced = letters
                replaced[index] = other
                offer(replaced, penalty: similar.contains { $0.contains(other) } ? 0 : 24)
            }
            if let first = Self.unstressed[letter] {
                for second in letters.indices.dropFirst(index + 1) {
                    guard let other = Self.unstressed[letters[second]] else { continue }
                    var unstressed = letters
                    unstressed[index] = first
                    unstressed[second] = other
                    offer(unstressed, penalty: 17)
                }
            }
        }
        for index in 0...letters.count {
            for letter in Self.alphabet {
                var longer = letters
                longer.insert(letter, at: index)
                let common = letter == "ь" || letter == "ъ" || letters[min(index, letters.count - 1)] == letter
                offer(longer, penalty: common ? (index == letters.count ? 7 : 4) : 21)
            }
        }
        return scores.map { (word: $0.key, score: $0.value) }
            .sorted { ($0.score, $0.word) < ($1.score, $1.word) }
    }
}
