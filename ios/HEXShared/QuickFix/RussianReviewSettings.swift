import Foundation

/// These preferences are separate from typing and from the choice of speech recognizer.
nonisolated struct RussianReviewSettings {
    enum Mode: Sendable { case punctuation, developer }

    private let defaults: UserDefaults?
    private static let enabledKey = "settings.reviewRussianDictation"
    private static let termsKey = "settings.reviewRussianDeveloperTerms"

    init(defaults: UserDefaults? = KeyboardBridge.sharedDefaults) {
        self.defaults = defaults
    }

    var isEnabled: Bool {
        get { defaults?.bool(forKey: Self.enabledKey) == true }
        nonmutating set { defaults?.set(newValue, forKey: Self.enabledKey) }
    }

    var developerTerms: Bool {
        get { defaults?.bool(forKey: Self.termsKey) == true }
        nonmutating set { defaults?.set(newValue, forKey: Self.termsKey) }
    }

    var mode: Mode? {
        guard isEnabled, !KeyboardIncognito.isOn(in: defaults) else { return nil }
        return developerTerms ? .developer : .punctuation
    }
}

/// A result carries formatting permissions only. Never copy a recording, vocabulary
/// or a second version of the transcript into the keyboard bridge for this feature.
nonisolated struct RussianReviewOptions: Codable, Equatable, Sendable {
    var capitalize: Bool
    let endsWithPeriod: Bool
    let developerTerms: Bool
    let mayReplacePeriod: Bool
}

nonisolated extension DictationPipeline.Preferences {
    func reviewOptions(
        for stages: DictationPipeline.Stages, language: String, local: Bool
    ) -> RussianReviewOptions? {
        guard let russianReview, local, style != .verbatim,
              stages.translated == nil, stages.translationFailure == nil,
              let code = Locale.Language(identifier: language).languageCode?.identifier, code == "ru" || code == "en",
              QuickFixChecker.fits(stages.formatted), !stages.formatted.isEmpty,
              stages.formatted.range(of: #"[А-Яа-яЁё]"#, options: .regularExpression) != nil else { return nil }

        // User spellings and replacements take precedence, including intentional lowercase.
        let words = " " + DictationText.phraseKey(stages.formatted) + " "
        func protected(_ term: String) -> Bool {
            let key = DictationText.phraseKey(term)
            return !key.isEmpty && words.contains(" " + key + " ")
        }
        guard !vocabulary.contains(where: protected),
              !corrections.contains(where: { protected($0.meant) }),
              !replacements.contains(where: { protected($0.meant) }) else { return nil }

        return RussianReviewOptions(
            capitalize: !lowercase && style != .casual,
            endsWithPeriod: endsWithPeriod && style == .polished,
            developerTerms: !lowercase && russianReview == .developer,
            mayReplacePeriod: !stages.cleaned.hasSuffix(".") && !stages.heard.hasSuffix(".")
        )
    }
}
