import Foundation

/// Serialize the keyboard's Russian requests, including teardown after dismissal.
actor RussianGrammar {
    static let shared = RussianGrammar(pack: .shared, punctuation: .shared)
    // The mixed model added about 26 MiB in the simulator. Leave room for the host UI
    // and fail back to word forms before allocating the inference workspace.
    static let loadBudget = 40 << 20
    static let inferenceBudget = 20 << 20

    private let pack: RussianGrammarPack?
    private let punctuation: RussianPunctuationPack?
    private let available: @Sendable () -> Int
    private var generation: UUID?
    private var punctuationGeneration: UUID?

    init(
        pack: RussianGrammarPack?, punctuation: RussianPunctuationPack? = nil,
        available: @escaping @Sendable () -> Int = KeyboardDevBudget.available
    ) {
        self.pack = pack
        self.punctuation = punctuation
        self.available = available
    }

    /// Sharing this actor with Proofbird prevents two inference workspaces from
    /// overlapping if the writer taps Quick Fix as a dictation finishes.
    func review(_ text: String, options: RussianReviewOptions) -> String? {
        guard !Task.isCancelled, let review = RussianDictationReview(text, options: options) else { return nil }
        let marks = punctuationMarks(for: review.modelInput)
        guard !Task.isCancelled else { return nil }
        return review.suggestion(marks: marks)
    }

    private func punctuationMarks(for words: [String]) -> [Int32] {
        #if ZVUKEY_KEYBOARD || DEBUG
        guard !words.isEmpty, let punctuation, let id = punctuation.installedID,
              available() >= RussianPunctuation.loadBudget, !Task.isCancelled else { return [] }
        let state = ParakeetLoadGuard(model: "russianPunctuation", build: Self.build + "/" + id.uuidString)
        if punctuationGeneration != id {
            state.noteLaunch()
            punctuationGeneration = id
        }
        guard !state.lastLoadWasInterrupted else { return [] }
        state.begin()
        var completed = false
        defer { state.end(loaded: completed) }
        guard let marks = try? RussianPunctuation.predict(words, pack: punctuation, available: available),
              punctuation.installedID == id, !Task.isCancelled else { return [] }
        completed = true
        return marks
        #else
        return []
        #endif
    }

    func knownWord(_ word: String) -> Bool {
        guard let pack, pack.installedID != nil,
              let forms = try? RussianTable(file: pack.verify("morphology.dat")) else { return false }
        return forms[word] != nil
    }

    func check(_ sentence: RussianSentence, spelling: RussianSpelling?) -> QuickFixChecker.Result {
        typealias Result = QuickFixChecker.Result
        let object = RussianCaseForms.directObject(sentence)
        guard let pack, let id = pack.installedID else {
            return Result(correction: object, source: .basic, note: object == nil ? .noPack : nil)
        }
        let state = ParakeetLoadGuard(model: "quickFixRussian", build: Self.build + "/" + id.uuidString)
        if generation != id {
            state.noteLaunch()
            generation = id
        }
        let limited = Result(correction: nil, source: .basic, note: .limited)
        do {
            try Task.checkCancellation()
            let forms = try RussianTable(file: pack.verify("morphology.dat"))
            let policy = RussianGrammarPolicy(forms: forms)
            if let corrected = policy.directObject(sentence) {
                return Result(correction: corrected, source: .russianForms)
            }
            if let object { return Result(correction: object, source: .basic) }
            let typo = spelling.flatMap { policy.spelling(sentence, using: $0) }
            if let typo { return Result(correction: typo, source: .russianSpelling) }
            #if ZVUKEY_KEYBOARD || DEBUG
            guard available() >= Self.loadBudget, !state.lastLoadWasInterrupted else { return limited }
            try Task.checkCancellation()
            state.begin()
            var completed = false
            defer { state.end(loaded: completed) }
            let tagger = try RussianTagger(pack: pack, available: available)
            let proposal = try tagger.correction(for: sentence, policy: policy, available: available)
            completed = true
            guard pack.installedID == id, !Task.isCancelled else { return limited }
            return Result(correction: proposal, source: .russianGrammar)
            #else
            // The Release app only installs data. The practice field uses the actual extension.
            return limited
            #endif
        } catch is CancellationError {
            return limited
        } catch RussianGrammarPack.Failure.memory {
            return limited
        } catch {
            return Result(correction: nil, source: .basic, note: .repair)
        }
    }

    private static let build = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? ""
}
