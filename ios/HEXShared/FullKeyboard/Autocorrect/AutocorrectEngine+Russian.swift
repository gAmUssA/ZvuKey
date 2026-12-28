import Foundation

@MainActor
extension AutocorrectEngine {
    /// Keep this to frequent, fixed spellings. Inflected endings need sentence context.
    private static let russianLastKeys = Dictionary(uniqueKeysWithValues: [
        "спасибо", "пожалуйста", "хорошо", "сегодня", "завтра", "сейчас"
    ].map { ($0.dropLast(), $0) })

    /// A dictionary can list a truncated form like «спасиб» before «спасибо».
    /// Only prefer a full word if the last tap missed by one key on this layout.
    func russianFinalTap(_ lower: String) -> String? {
        guard language == .russian, layoutLanguage == .russian || layoutLanguage == .russianPhonetic,
              let word = Self.russianLastKeys[lower.dropLast()],
              let last = lower.last, let expected = word.last, last != expected,
              Self.areAdjacentKeys(last, expected, language: layoutLanguage, letters: layoutLetters),
              checker.isWordValid(word) else { return nil }
        return word
    }
}
