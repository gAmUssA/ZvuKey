import CoreGraphics

/// The small corner character of English QWERTY, typed by a hold or a short pull down, and of
/// the Cyrillic Russian layouts, typed by the pull alone (so shown only with Key flicks).
/// Digits disappear when the number row is visible. Docked iPads keep their key flicks, and
/// Транслит its Cyrillic hints.
nonisolated enum KeyboardHints {
    /// On in Jex. The engine tests that pin Apple's own long presses and blank space bar turn it
    /// off; the typing gate keeps it on, as it ships.
    nonisolated(unsafe) static var isEnabled = true

    private static let digits = "1234567890".map(String.init)
    private static let middle = ["@", "#", "$", "%", "&", "-", "(", ")", ":"]
    private static let bottom = ["\"", "'", ",", ".", "!", "?", "/"]

    private static let qwerty = ["qwertyuiop", "asdfghjkl", "zxcvbnm"]

    /// By position, so the first keys of each row match English: ₽ takes $'s place, and the
    /// keys Russian has beyond English's get № ; + … and —.
    private static let russianRows = [
        digits + ["№"], ["@", "#", "₽", "%", "&", "-", "(", ")", ":", ";", "+"], bottom + ["…", "—"]
    ]
    private static let cyrillic = [
        ["йцукенгшщзх", "фывапролджэ", "ячсмитьбю"],
        ["яшертыуиопэ", "асдфгчйклжщ", "зхцвбнмью"],
        ["явертыуиопш", "асдфгхйклчщ", "зьцжбнмэю"]
    ]

    static func add(to keys: inout [KeyboardKey], layer: KeyboardLayer, language: KeyboardLanguage, numberRow: Bool) {
        guard isEnabled, layer == .letters else { return }
        let faces: [[String]]
        var rows: [[String]]
        switch language {
        case .english: (faces, rows) = ([qwerty], [digits, middle, bottom])
        case .russian, .russianPhonetic:
            guard KeyboardFlicks.isEnabled else { return }
            (faces, rows) = (cyrillic, russianRows)
        default: return
        }
        if numberRow { rows[0] = [] }
        for row in 0..<3 where !rows[row].isEmpty {
            let letters = keys.indices.filter { keys[$0].row == row && keys[$0].shifted == nil && keys[$0].character?.first?.isLetter == true }
            // By letter, not position: the Duo's split keyboard repeats G and V on both halves,
            // and each copy gets its hint.
            let shown = Set(letters.compactMap { keys[$0].character })
            let faceRows = faces.map { $0[row].map(String.init) }
            guard let face = faceRows.first(where: { Set($0) == shown }) else { continue }
            let hints = Dictionary(uniqueKeysWithValues: zip(face, rows[row]))
            for i in letters {
                keys[i].hint = keys[i].character.flatMap { hints[$0] }
            }
        }
    }
}
