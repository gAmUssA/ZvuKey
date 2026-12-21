import Foundation

/// Treat model output as an edit proposal. Reject common signs of a reply, translation,
/// changed facts or a rewrite, even though the writer still reviews every correction.
nonisolated enum QuickFixGuard {
    static func accepts(_ candidate: String, for original: String) -> Bool {
        guard !candidate.isEmpty, QuickFixChecker.fits(candidate),
              candidate == candidate.trimmingCharacters(in: .whitespacesAndNewlines),
              !QuickFixChecker.containsLiteral(candidate),
              QuickFixChecker.language(of: candidate) == QuickFixChecker.language(of: original),
              markers(in: candidate) == markers(in: original),
              candidate.filter(isSymbol) == original.filter(isSymbol),
              candidate.filter(\.isNewline) == original.filter(\.isNewline) else { return false }

        let before = words(in: original)
        let after = words(in: candidate)
        guard !before.isEmpty, !after.isEmpty,
              before.filter(anchors.contains) == after.filter(anchors.contains) else { return false }
        // A sentence can start with a name. Don't treat Alice → Alicia as a spelling fix.
        if original.first?.isUppercase == true, let initial = before.first,
           !helpers.contains(initial), !after.contains(initial) { return false }

        let edits = after.difference(from: before)
        let budget = max(1, (before.count + 2) / 3)
        guard max(edits.insertions.count, edits.removals.count) <= budget else { return false }
        let content = before.filter { !helpers.contains($0) }
        let revised = after.filter { !helpers.contains($0) }
        return content.count == revised.count && zip(content, revised).allSatisfy(related)
    }

    private static let anchors: Set<String> = [
        "i", "you", "she", "he", "it", "we", "they", "me", "him", "her", "us", "them", "my", "your", "their",
        "no", "not", "never", "nothing", "nobody", "none", "without", "cannot", "only", "always", "all",
        "was", "had", "did", "will", "would", "could", "should", "must", "from",
        "я", "ты", "вы", "он", "она", "мы", "они", "оно", "не", "ни", "нет", "никогда", "никто", "без", "из", "от"
    ]

    private static let helpers: Set<String> = [
        "a", "an", "the", "to", "at", "of", "in", "on", "for", "from", "by", "with",
        "is", "are", "am", "has", "have", "do", "does",
        "в", "во", "на", "по", "за", "под", "к", "из", "от", "из-за", "со", "с", "о", "об", "у"
    ]

    // Count equivalent inflections together. Keep past auxiliaries distinct so a correction
    // like "We has a meeting" → "We had a meeting" falls back to "We have a meeting".
    private static let forms = [
        "were": "was", "it's": "its", "you're": "your",
        "goes": "go", "went": "go", "gone": "go", "saw": "see", "seen": "see",
        "ate": "eat", "eaten": "eat", "gave": "give", "given": "give",
        "took": "take", "taken": "take", "wrote": "write", "written": "write",
        "knew": "know", "known": "know", "came": "come", "ran": "run"
    ]

    private static func related(_ lhs: String, _ rhs: String) -> Bool {
        if lhs == rhs { return true }
        guard lhs.count > 2, rhs.count > 2 else { return false }
        if max(lhs.count, rhs.count) <= 4 { return lhs == rhs + "s" || rhs == lhs + "s" }
        return lhs.prefix(2) == rhs.prefix(2) && lhs.difference(from: rhs).count <= 3
    }

    private static func words(in text: String) -> [String] {
        let normalized = text.lowercased().replacingOccurrences(of: "’", with: "'")
            .replacingOccurrences(of: #"\bcan(?:'?t|not)\b"#, with: "can not", options: .regularExpression)
            .replacingOccurrences(
                of: #"\b(do|does|did|is|are|was|were|have|has|had|could|would|should|must)n'?t\b"#,
                with: "$1 not", options: .regularExpression
            )
        return normalized.split { !$0.isLetter && $0 != "'" }.map { forms[String($0)] ?? String($0) }
    }

    private static func isSymbol(_ character: Character) -> Bool {
        character.isSymbol || character.unicodeScalars.contains { $0.properties.isEmojiPresentation }
    }

    private static func markers(in text: String) -> [String] {
        // Preserve signed numbers, proper names, brand capitalization and quotation marks.
        let pattern = #"[+−-]?\d+(?:[.,:–-]\d+)*|(?<!^)\b\p{Lu}\p{L}*|\p{L}+\p{Lu}\p{L}*|["“”«»%‰]"#
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return [] }
        return regex.matches(in: text, range: NSRange(text.startIndex..., in: text)).compactMap {
            Range($0.range, in: text).map { String(text[$0]) }
        }
    }
}
