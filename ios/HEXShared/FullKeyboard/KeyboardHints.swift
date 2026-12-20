import CoreGraphics

/// A hold offers the English QWERTY shortcut under the finger regardless of the hint corner.
/// Digits disappear when the number row is visible. Docked iPads keep their key flicks.
nonisolated enum KeyboardHints {
    /// On in Jex. The engine tests that pin Apple's own long presses and blank space bar turn it
    /// off; the typing gate keeps it on, as it ships.
    nonisolated(unsafe) static var isEnabled = true

    private static let digits = "1234567890".map(String.init)
    private static let middle = ["@", "#", "$", "%", "&", "-", "(", ")", ":"]
    private static let bottom = ["\"", "'", ",", ".", "!", "?", "/"]

    private static let qwerty = ["qwertyuiop", "asdfghjkl", "zxcvbnm"]

    static func add(to keys: inout [KeyboardKey], layer: KeyboardLayer, language: KeyboardLanguage, numberRow: Bool) {
        guard isEnabled, layer == .letters, language == .english else { return }
        let rows: [[String]] = [numberRow ? [] : digits, middle, bottom]
        for row in 0..<3 where !rows[row].isEmpty {
            let letters = keys.indices.filter { keys[$0].row == row && keys[$0].shifted == nil && keys[$0].character?.first?.isLetter == true }
            // By letter, not position: the Duo's split keyboard repeats G and V on both halves,
            // and each copy gets its hint.
            guard Set(letters.compactMap { keys[$0].character }) == Set(qwerty[row].map(String.init)) else { continue }
            let hints = Dictionary(uniqueKeysWithValues: zip(qwerty[row].map(String.init), rows[row]))
            for i in letters {
                keys[i].hint = keys[i].character.flatMap { hints[$0] }
            }
        }
    }
}
