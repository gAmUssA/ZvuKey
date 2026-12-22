import Foundation

/// One CPU session per explicit check. The extension relinquishes the mapped model,
/// worker threads and input tensors as soon as the preview is ready.
nonisolated final class RussianTagger {
    private typealias Failure = RussianGrammarPack.Failure
    private struct Edits: Decodable {
        let labels: [String]
        let blocked: [String]
    }

    private let pieces: RussianTable
    private let verbs: RussianTable
    private let edits: Edits
    private let session: OpaquePointer

    init(pack: RussianGrammarPack, available: () -> Int) throws {
        pieces = try RussianTable(file: pack.verify("pieces.dat"))
        verbs = try RussianTable(file: pack.verify("verbs.dat"))
        edits = try JSONDecoder().decode(Edits.self, from: Data(contentsOf: pack.verify("edits.json")))
        let file = try pack.verify("model.ort")
        try Task.checkCancellation()
        // The host can consume memory while we verify the files. Check again before loading.
        guard available() >= RussianGrammar.loadBudget else { throw Failure.memory }
        guard edits.labels.count == 842, edits.labels.first == "$KEEP",
              let session = ZVKTaggerOpen(file.path) else { throw Failure.inference }
        self.session = session
    }

    deinit { ZVKTaggerClose(session) }

    /// Longest-match WordPiece, preserving case. Input has already passed RussianSentence.
    private func tokenize(_ word: String) -> [Int64] {
        var tokens: [Int64] = []
        var remaining = word[...]
        while !remaining.isEmpty {
            var prefix = remaining
            while !prefix.isEmpty {
                let piece = (tokens.isEmpty ? "" : "##") + prefix
                if let value = pieces[piece], let token = Int64(value) {
                    tokens.append(token)
                    break
                }
                prefix = prefix.dropLast()
            }
            if prefix.isEmpty { return [100] }
            remaining = remaining.dropFirst(prefix.count)
        }
        return tokens
    }

    private func predict(_ sentence: RussianSentence) throws -> [Int32] {
        var tokens: [Int64] = [101]
        var positions: [Int32] = [0]
        for word in sentence.tokens {
            positions.append(Int32(tokens.count))
            tokens.append(contentsOf: tokenize(word))
        }
        tokens.append(102)
        try Task.checkCancellation()
        var labels = [Int32](repeating: 0, count: positions.count)
        guard ZVKTaggerRun(session, tokens, tokens.count, positions, positions.count, &labels)
        else { throw Failure.inference }
        return labels
    }

    /// Only form changes contributed safe grammar fixes in the evaluation. Never execute
    /// insertions, deletions, merges, arbitrary replacements or edits to the start token.
    private func transform(_ word: String, label: String) -> String? {
        if label.hasPrefix("$TRANSFORM_VERB_") {
            return verbs[word + "_" + label.dropFirst("$TRANSFORM_VERB_".count)]
        }
        if label.hasPrefix("$TRANSFORM_SUF_") {
            let pair = label.dropFirst("$TRANSFORM_SUF_".count).split(separator: "_", omittingEmptySubsequences: false)
            guard pair.count == 2, word.hasSuffix(pair[0]) else { return nil }
            return String(word.dropLast(pair[0].count) + pair[1])
        }
        if label == "$TRANSFORM_SWAP_1_ться_тся", word.hasSuffix("ться") { return word.dropLast(4) + "тся" }
        if label == "$TRANSFORM_SWAP_1_тся_ться", word.hasSuffix("тся") { return word.dropLast(3) + "ться" }
        return nil
    }

    private func blocked(_ replacement: String, at index: Int, in sentence: RussianSentence) -> Bool {
        let word = sentence.tokens[index]
        let marked = sentence.replacing(index, with: "[\(word) -> \(replacement)]")
        let context = "^ " + marked.tokens.joined(separator: " ") + " $"
        return edits.blocked.contains { context.contains(" " + $0 + " ") || context.hasPrefix($0 + " ") }
    }

    func correction(
        for original: RussianSentence, policy: RussianGrammarPolicy, available: () -> Int
    ) throws -> String? {
        var sentence = original
        var seen = Set([original.text])
        for _ in 0..<5 {
            try Task.checkCancellation()
            guard available() >= RussianGrammar.inferenceBudget else { throw Failure.memory }
            let labels = try predict(sentence)
            try Task.checkCancellation()
            var updated = sentence
            guard labels[0] == 0 else { return nil }
            for (index, word) in sentence.tokens.enumerated() {
                let label = Int(labels[index + 1])
                guard label != 0 else { continue }
                guard edits.labels.indices.contains(label),
                      let new = transform(word, label: edits.labels[label]),
                      !blocked(new, at: index, in: sentence) else { return nil }
                updated = updated.replacing(index, with: new)
            }
            if updated == sentence { break }
            guard policy.accepts(updated, for: original), seen.insert(updated.text).inserted else { return nil }
            sentence = updated
        }
        return sentence == original ? nil : sentence.text
    }
}
