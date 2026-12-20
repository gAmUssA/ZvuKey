/// The only text still open to revision is one key sequence (at most "shch").
/// Earlier letters have already been inserted, including any pre-existing host text.
nonisolated struct RussianTransliterator {
    typealias Edit = (replaced: String, inserted: String)

    private static let letters: [String: String] = [
        "q": "я", "w": "в", "e": "е", "r": "р", "t": "т", "y": "ы", "u": "у", "i": "и", "o": "о", "p": "п",
        "a": "а", "s": "с", "d": "д", "f": "ф", "g": "г", "h": "х", "j": "й", "k": "к", "l": "л", "'": "ь",
        "z": "з", "x": "х", "c": "ц", "v": "в", "b": "б", "n": "н", "m": "м"
    ]
    private static let capitals = letters.mapValues { $0.uppercased() }
    private static let combinations = [
        "sh": "ш", "zh": "ж", "ch": "ч", "shch": "щ", "kh": "х", "ts": "ц",
        "ya": "я", "yu": "ю", "yo": "ё", "ye": "е", "eh": "э", "''": "ъ"
    ]

    /// Reverse the tap rules once. Prefer "ya" to "q", "kh" to "h" or "x", and
    /// the common "e" and "y" in "russkiy". No detour to punctuation for ь or ъ.
    static let swipeSpellings: [Character: [String]] = {
        var spellings: [Character: [String]] = ["е": ["e"], "й": ["y"]]
        for table in [combinations, letters] {
            for (keys, output) in table.sorted(by: { $0.key < $1.key }) {
                guard let letter = output.first else { continue }
                let path = keys.hasPrefix("'") ? "" : keys
                if spellings[letter]?.first != path { spellings[letter, default: []].append(path) }
            }
        }
        return spellings
    }()

    private var keys = ""
    private var steps: [String] = []
    var text: String { steps.last ?? "" }

    static func accepts(_ character: String) -> Bool { letters[character] != nil }

    /// A tap changes the current sequence only when the keys form a known combination
    /// or its prefix. The first key determines case, so Shift-S then h gives Ш.
    func preview(_ key: String, after previous: Character?, uppercase: Bool = false) -> Edit? {
        let lower = key.lowercased()
        guard var letter = Self.letters[lower] else { return nil }
        let capital = uppercase || key.first?.isUppercase == true
        let joined = keys + lower
        if let combined = Self.combinations[joined] {
            return (text, text.first?.isUppercase == true ? combined.uppercased() : combined)
        }
        // The c stays visible until the final h of shch. Plain sch is с + ч (счёт).
        if joined == "shc" {
            return (text, text + (capital ? "Ц" : "ц"))
        }
        // moy → мой, my → мы. A following vowel can still turn y into я, ё or ю.
        if lower == "y", let previous, "аеёиоуыэюя".contains(previous.lowercased()) {
            letter = "й"
        }
        return ("", capital ? letter.uppercased() : letter)
    }

    /// Show the next output, including combinations, without committing a key.
    func hints(after previous: Character?, uppercase: Bool) -> [String: String] {
        var labels = uppercase ? Self.capitals : Self.letters
        // Most frames use the unmodified table. Only y and the next letter of an
        // unfinished combination can change their output.
        if let result = preview("y", after: previous, uppercase: uppercase), result.inserted != labels["y"] {
            labels["y"] = result.inserted
        }
        guard !keys.isEmpty else { return labels }
        for (sequence, letter) in Self.combinations where sequence.dropLast() == keys {
            labels[String(sequence.suffix(1))] = text.first?.isUppercase == true ? letter.uppercased() : letter
        }
        return labels
    }

    mutating func type(_ key: String, after previous: Character?, uppercase: Bool = false) -> Edit? {
        guard let edit = preview(key, after: previous, uppercase: uppercase) else { return nil }
        if edit.replaced.isEmpty {
            keys = ""
            steps.removeAll(keepingCapacity: true)
        }
        keys += key.lowercased()
        steps.append(edit.inserted)
        return edit
    }

    /// Backspace undoes one tap in the active combination, including its capitalization.
    mutating func backspace() -> String? {
        guard !keys.isEmpty else { return nil }
        keys.removeLast()
        steps.removeLast()
        return text
    }
}
