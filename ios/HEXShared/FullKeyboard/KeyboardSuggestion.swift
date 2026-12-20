nonisolated enum WordSuggestionPlacement: String, CaseIterable, Sendable {
    case left, automatic, right

    func slot(forRank rank: Int) -> Int {
        self == .right ? 2 - rank : rank
    }
}

/// The engine supplies the default order. Only the view changes the slots for a preferred hand.
nonisolated struct KeyboardSuggestion: Equatable, Sendable {
    enum Kind: Equatable, Sendable {
        /// Keeps the exact characters and teaches the keyboard to preserve them.
        case keepLiteral
        /// Best replacement or completion. Auto-replace highlights when Space will apply it.
        case primary(autoReplace: Bool)
        /// Runner-up completion or spelling guess.
        case secondary
        /// A word that can follow the one just finished. Only an explicit pick inserts it.
        case nextWord
        /// An emoji for the word just finished (Settings › Keyboard › Emoji), offered after a space,
        /// when the strip has no words to show.
        case emoji
        /// Another reading of the word just swiped (Settings › Keyboard › Swipe typing): tapping it
        /// puts it in that word's place.
        case swiped
        /// What you typed before autocorrect changed it, offered once the cursor is back at the
        /// end of the corrected words (delete takes only their space): tapping it puts it back.
        case revert
    }

    let displayText: String
    let replacement: String
    let kind: Kind

    var willAutoReplace: Bool {
        if case .primary(let auto) = kind { return auto }
        return false
    }
}
