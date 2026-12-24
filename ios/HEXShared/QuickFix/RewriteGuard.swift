import Foundation

/// A rewrite may trim filler or substitute a familiar short expression.
/// The writer still decides whether the meaning holds.
nonisolated enum RewriteGuard {
    private static let phrases: [(String, String)] = [
        ("at this point in time", "now"), ("at the present time", "now"), ("at the present moment", "now"),
        ("in order to", "to"), ("in the event that", "if"),
        ("due to the fact that", "because"),
        ("в данный момент времени", "сейчас"), ("в данный момент", "сейчас"),
        ("в настоящий момент времени", "сейчас"), ("в настоящий момент", "сейчас"),
        ("на данный момент", "сейчас"), ("в настоящее время", "сейчас"),
        ("в ближайшее время", "скоро"), ("для того чтобы", "чтобы"), ("в случае если", "если")
    ]

    static func shorterPhrase(in text: String) -> String? {
        for (phrase, short) in phrases {
            guard let range = text.range(of: phrase, options: .caseInsensitive),
                  range.lowerBound == text.startIndex || text[..<range.lowerBound].last == " ",
                  range.upperBound == text.endIndex || text[range.upperBound].isWhitespace ||
                  ".,!?…".contains(text[range.upperBound]) else { continue }
            let match = text[range]
            let capital = range.lowerBound == text.startIndex && match.first?.isUppercase == true
            guard match == (capital ? phrase.prefix(1).uppercased() + phrase.dropFirst() : phrase) else { continue }
            if ["to", "because", "if", "чтобы", "если"].contains(short) {
                let suffix = text[range.upperBound...].drop(while: \.isWhitespace)
                guard suffix.first?.isLetter == true else { continue }
            }
            // “Put the files in order” may describe sorting, even before an infinitive.
            if short == "to", text[..<range.lowerBound].range(
                of: #"\b(put|sort|set|arrange|keep|kept|organize)\b"#,
                options: [.regularExpression, .caseInsensitive]
            ) != nil { continue }
            return text.replacingCharacters(in: range, with: capital ? short.capitalized : short)
        }
        return nil
    }

    static func accepts(_ candidate: String, for original: String) -> Bool {
        guard !candidate.isEmpty, QuickFixChecker.fits(candidate), candidate.count < original.count,
              !QuickFixChecker.containsLiteral(candidate),
              candidate == candidate.trimmingCharacters(in: .whitespacesAndNewlines),
              !candidate.contains(where: \.isNewline), !candidate.contains("  "),
              QuickFixChecker.language(of: candidate) == QuickFixChecker.language(of: original) else { return false }

        let before = original.split(whereSeparator: \.isWhitespace)
        guard candidate.split(whereSeparator: \.isWhitespace).count < before.count else { return false }
        let after = words(in: candidate)
        guard after.count >= 2 else { return false }
        if compatible(after, with: words(in: original)) { return true }
        guard let shortened = shorterPhrase(in: original) else { return false }
        return compatible(after, with: words(in: shortened))
    }

    private static func words(in text: String) -> [Substring] {
        // A recipient can precede the object in “send me the report”. Keep every other word in order.
        let reordered = text.replacingOccurrences(
            of: #"\b(send|show|give|pass|bring) (the|a|an) ([a-z]+) to (me|us|him|her|them)\b"#,
            with: "$1 $4 $2 $3", options: .regularExpression
        )
        return reordered.split(whereSeparator: \.isWhitespace)
    }

    /// Only exact filler spans may disappear. Keeping punctuation on its word also
    /// keeps commas, times, names, emoji and negations attached to the right clause.
    private static func compatible(_ after: [Substring], with before: [Substring]) -> Bool {
        guard after.count * 2 >= before.count else { return false }
        var source = before[...]
        var suggestion = after[...]
        while let word = source.first {
            if word == suggestion.first {
                source = source.dropFirst()
                suggestion = suggestion.dropFirst()
            } else if let cut = fillers.first(where: { source.starts(with: $0) }) {
                source = source.dropFirst(cut.count)
            } else {
                return false
            }
        }
        return suggestion.isEmpty
    }

    private static let fillers: [[Substring]] = [
        "actually", "basically", "personally", "really", "kindly", "absolutely", "quite", "very",
        "in the process of", "a total of", "as a matter of fact",
        "как раз", "ещё раз лично", "еще раз лично", "лично", "действительно", "по сути", "на самом деле"
    ].map { $0.split(separator: " ") }
}
