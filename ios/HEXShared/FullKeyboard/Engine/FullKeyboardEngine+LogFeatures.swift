import Foundation

extension FullKeyboardEngine {
    /// Local log features only. Dictionary checks run only while recording is enabled.
    func correctionFeatures(from: String, to: String) -> [TypingLogField] {
        guard typingLog != nil else { return [] }
        let a = Array(from.lowercased()), b = Array(to.lowercased())
        func distance(spatial: Bool) -> Int {
            var previous = Array(0...b.count).map(Double.init)
            for (i, left) in a.enumerated() {
                var row = [Double(i + 1)]
                for (j, right) in b.enumerated() {
                    var substitution = left == right ? 0.0 : 1.0
                    if spatial, left != right,
                       let x = layout.keys.first(where: { $0.character == String(left) }),
                       let y = layout.keys.first(where: { $0.character == String(right) }) {
                        substitution = hypot(x.frame.midX - y.frame.midX, x.frame.midY - y.frame.midY)
                            / max(1, layout.letterWidth)
                    }
                    row.append(min(previous[j + 1] + 1, row[j] + 1, previous[j] + substitution))
                }
                previous = row
            }
            return Int(previous.last!.rounded())
        }
        func known(_ word: String) -> Bool {
            autocorrect.checker.isWordValid(word)
                || autocorrect.partner?.checker.isWordValid(word) == true
        }
        return [
            TypingLogField("editDist", .int(distance(spatial: false))),
            TypingLogField("keyDist", .int(distance(spatial: true))),
            TypingLogField("fromInDict", .bool(known(from))),
            TypingLogField("toInDict", .bool(known(to))),
            TypingLogField("partnerLanguage", .text(autocorrect.partner?.language.rawValue)),
        ]
    }

    /// Neural LM decision telemetry for a forward `autocorrect` edit. Returns `[]` while logging is off.
    func forwardLMFields(before leftContext: String, replacement: String, sureOnly: Bool) -> [TypingLogField] {
        guard typingLog != nil else { return [] }
        guard !sureOnly, autocorrect.typingLMReadsField, let typingLM = autocorrect.typingLM else {
            return lmFields(.off)
        }
        let lookup = typingLM.lookupState(leftContext: leftContext)
        guard lookup == .hit else {
            return lmFields(lookup)
        }
        guard let diagnostic = autocorrect.lastFixNeuralDiagnostic else {
            return lmFields(.off, ms: typingLM.lastPrefetchMS)
        }
        guard diagnostic.scored else {
            return lmFields(.multiToken, ms: diagnostic.prefetchMS ?? typingLM.lastPrefetchMS)
        }
        let chosen = (diagnostic.chosen ?? replacement).lowercased()
        return lmFields(
            .hit, ms: diagnostic.prefetchMS ?? typingLM.lastPrefetchMS, delta: diagnostic.deltaLogProb,
            changed: chosen != diagnostic.bigramPick?.lowercased(), bigramPick: diagnostic.bigramPick ?? "<none>"
        )
    }

    /// Neural LM decision telemetry for a `swipe` insert edit, matching `forwardLMFields`.
    /// Returns `[]` while logging is off.
    func swipeLMFields(
        leftContext: String,
        chosen: String,
        bigramPick: String?,
        diagnostic: SwipeNeuralBlend.Diagnostic?
    ) -> [TypingLogField] {
        guard typingLog != nil else { return [] }
        guard autocorrect.typingLMReadsField, let typingLM = autocorrect.typingLM else {
            return lmFields(.off)
        }
        let lookup = typingLM.lookupState(leftContext: leftContext)
        guard lookup == .hit else {
            return lmFields(lookup)
        }
        guard let diagnostic, diagnostic.snapshotPresent else {
            return lmFields(.off, ms: typingLM.lastPrefetchMS)
        }
        let chosenLower = chosen.lowercased()
        let bigramLower = bigramPick?.lowercased()
        let changed = bigramLower != nil && chosenLower != bigramLower
        let chosenLP = diagnostic.logProbs[chosenLower]
        let bigramLP = bigramLower.flatMap { diagnostic.logProbs[$0] }
        let scored = diagnostic.scored && (chosenLP != nil || changed)
        guard scored else {
            return lmFields(.multiToken, ms: diagnostic.prefetchMS ?? typingLM.lastPrefetchMS)
        }
        var delta: Double?
        if let chosenLP, let bigramLP { delta = chosenLP - bigramLP }
        return lmFields(
            .hit, ms: diagnostic.prefetchMS ?? typingLM.lastPrefetchMS, delta: delta,
            changed: changed, bigramPick: bigramPick
        )
    }

    private func lmFields(
        _ state: TypingLMLookupState, ms: Double? = nil, delta: Double? = nil, changed: Bool = false, bigramPick: String? = nil
    ) -> [TypingLogField] {
        var fields = [TypingLogField("lm_state", .string(state.rawValue))]
        if let ms { fields.append(TypingLogField("lm_ms", .number(ms, places: 2))) }
        if let delta { fields.append(TypingLogField("lm_delta", .number(delta, places: 2))) }
        fields.append(TypingLogField("lm_changed_pick", .bool(changed)))
        if changed, let bigramPick { fields.append(TypingLogField("bigram_pick", .string(bigramPick))) }
        return fields
    }
}
