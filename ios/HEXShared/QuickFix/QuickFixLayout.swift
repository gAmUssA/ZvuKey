import Foundation

/// A position on QWERTY has exactly one Russian counterpart. Extra letters at the
/// right edge of a Russian row have no reverse mapping, even on a split keyboard.
nonisolated enum QuickFixLayout: String, CaseIterable, Sendable {
    case standard = "ЙЦУКЕН"
    case sherty = "ЯШЕРТЫ"
    case verty = "ЯВЕРТЫ"

    struct Choice: Equatable, Sendable {
        let layout: QuickFixLayout
        let text: String
        let toEnglish: Bool

        var direction: String {
            toEnglish ? "\(layout.rawValue) → QWERTY" : "QWERTY → \(layout.rawValue)"
        }
    }

    private var rows: [[String]] {
        switch self {
        case .standard: KeyboardLanguage.russian.letterRows
        case .sherty: KeyboardLanguage.russianPhonetic.letterRows(.own)
        case .verty: KeyboardLanguage.russianPhonetic.letterRows(.yaverty)
        }
    }

    private static let maps = allCases.map { layout in
        let pairs = zip(KeyboardLanguage.english.letterRows(.qwerty), layout.rows).flatMap { latin, russian in
            zip(latin, russian).flatMap { key, letter in
                [(key, letter), (letter, key),
                 (key.uppercased(), letter.uppercased()), (letter.uppercased(), key.uppercased())]
            }
        }
        return (layout, Dictionary(uniqueKeysWithValues: pairs))
    }

    static func choices(for text: String) -> [Choice] {
        guard QuickFixChecker.fits(text), !QuickFixChecker.containsLiteral(text),
              let language = QuickFixChecker.language(of: text) else { return [] }
        return maps.compactMap { layout, map in
            var output = ""
            for character in text {
                if character.isLetter {
                    guard let replacement = map[String(character)] else { return nil }
                    output += replacement
                } else {
                    output.append(character)
                }
            }
            return Choice(layout: layout, text: output, toEnglish: language == "ru")
        }
    }
}
