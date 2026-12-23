import Foundation

/// Consult the typing model only for one gap. An English spelling must be unique
/// before context is checked. Never choose between homophones by popularity.
nonisolated enum EnglishSoundMatch {
    static func spelling(
        _ sound: String, before: String?, after: String?, in model: TypingDecoderModel
    ) -> String? {
        var match: String?
        for spelling in candidates(sound) where model.index(of: spelling) != nil {
            guard match == nil || match == spelling else { return nil }
            match = spelling
        }
        guard let match,
              before.map({ model.hasPair($0, match) }) == true || after.map({ model.hasPair(match, $0) }) == true
        else { return nil }
        return match
    }

    /// Exhaust a small, bounded search or return nothing. A truncated list could
    /// make an ambiguous spelling look unique.
    private static func candidates(_ sound: String) -> [String] {
        var rest = sound[...]
        var variants = [""]
        while let letter = rest.first {
            let options: [String]
            if let cluster = clusters.first(where: { rest.hasPrefix($0.sound) }) {
                options = cluster.spellings
                rest.removeFirst(cluster.sound.count)
            } else if let spellings = letters[letter] {
                options = spellings
                rest.removeFirst()
            } else {
                return []
            }
            guard variants.count * options.count <= 64 else { return [] }
            variants = variants.flatMap { prefix in options.map { prefix + $0 } }
        }
        return variants + variants.map { $0 + "e" }
    }

    private static let clusters: [(sound: String, spellings: [String])] = [
        ("ейшн", ["ation"]), ("эйшн", ["ation"]), ("ейшен", ["ation"]), ("шен", ["tion", "sion"]),
        ("шн", ["tion", "sion"]), ("жн", ["sion"]), ("инг", ["ing"]), ("дж", ["j", "g", "dg"]),
        ("кс", ["x", "ks"]), ("ай", ["i", "y"]), ("ей", ["a", "ay"]), ("эй", ["a", "ay"]),
        ("оу", ["o", "ow"]), ("ау", ["ow", "ou"])
    ]

    private static let letters: [Character: [String]] = [
        "а": ["a", "u"], "б": ["b"], "в": ["v", "w"], "г": ["g"], "д": ["d"], "е": ["e"], "ё": ["e"],
        "ж": ["g", "j"], "з": ["z", "s"], "и": ["i", "e", "ee"], "й": ["y"], "к": ["k", "c"], "л": ["l"],
        "м": ["m"], "н": ["n"], "о": ["o"], "п": ["p"], "р": ["r"], "с": ["s", "c"], "т": ["t"],
        "у": ["u", "oo"], "ф": ["f", "ph"], "х": ["h"], "ц": ["ts"], "ч": ["ch", "tch"], "ш": ["sh"],
        "ы": ["i"], "э": ["e", "a"], "ю": ["u", "yu"], "я": ["ia", "ya"]
    ]
}
