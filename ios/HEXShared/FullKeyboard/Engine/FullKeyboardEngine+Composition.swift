import UIKit

/// Both input methods render into the host as the user types. Switching languages commits
/// the current sequence, so at most one composer has text at any time.
nonisolated struct KeyboardComposition {
    static let anchorLength = 32
    var hangul = HangulComposer()
    var russian = RussianTransliterator()
    var text: String { hangul.isEmpty ? russian.text : hangul.text }

    /// Anchor the editable text to its position, even in a field with repeated words.
    var beforeTail = ""
    var afterText: String?
    var documentIdentifier: UUID?
}

@MainActor
extension FullKeyboardEngine {
    /// Keep Latin input literal when a field requests credentials, a URL or ASCII.
    var transliteratesRussian: Bool {
        language == .russianTranslit && layerState.layer == .letters && !needsLiteralText
    }

    /// Return false for ordinary keys and punctuation so they use the normal typing path.
    func typeComposedCharacter(_ character: String) -> Bool {
        guard layerState.layer == .letters else { return false }
        let hangul = language == .korean && koreanKeyboardEnabled
        guard hangul || transliteratesRussian else { return false }
        let isInput = hangul ? HangulComposer.isJamo(character) : RussianTransliterator.accepts(character)
        guard isInput else {
            commitComposition()
            return false
        }
        commitCompositionIfHostMoved()
        // A swipe holds its own implicit space, separate from a strip suggestion.
        spaceBeforeNextWord(character)
        if hangul {
            let old = composition.hangul.text
            let jamo = isUppercase ? HangulComposer.shifted(character) : character
            let new = composition.hangul.type(jamo)
            replaceComposition(old, new, source: "hangul")
            shift.didTypeOneShot()
        } else {
            let previous = typingContext?.last
            guard let edit = composition.russian.type(character, after: previous, uppercase: isUppercase) else {
                return false
            }
            shift.didType()
            replaceComposition(edit.replaced, edit.inserted, source: "translit")
        }
        logState("typed")
        return true
    }

    /// One press removes one keystroke from an unfinished sequence (ш → с, 한 → 하).
    func deleteCompositionBackward() -> Bool {
        let old = composition.text
        guard !old.isEmpty else { return false }
        guard compositionIsBeforeCursor() else {
            commitComposition()
            return false
        }
        if transliteratesRussian, let new = composition.russian.backspace() {
            replaceComposition(old, new, source: "translit")
        } else if language == .korean, koreanKeyboardEnabled, let new = composition.hangul.backspace() {
            replaceComposition(old, new, source: "hangul")
        } else {
            commitComposition()
            return false
        }
        return true
    }

    /// The text is already in the field. All other editing actions just forget the sequence.
    func commitComposition() {
        guard !composition.text.isEmpty else { return }
        composition = KeyboardComposition()
    }

    func commitCompositionIfHostMoved() {
        guard ownEditDepth == 0, !composition.text.isEmpty else { return }
        if !compositionIsBeforeCursor() { commitComposition() }
    }

    private func compositionIsBeforeCursor() -> Bool {
        guard language != .russianTranslit || transliteratesRussian,
              (target.selectedText ?? "").isEmpty else { return false }
        // UIKit can report a document identifier for the first time after the first key.
        if let document = composition.documentIdentifier, let current = target.documentIdentifier,
           document != current { return false }
        guard (target.documentContextAfterInput ?? "") == (composition.afterText ?? "") else { return false }
        let expected = composition.beforeTail + composition.text
        func matches(_ context: String?) -> Bool {
            guard let context else { return false }
            // When the original prefix was short, a longer prefix with the same ending
            // can be a different occurrence of the same letter in the same field.
            if composition.beforeTail.count < KeyboardComposition.anchorLength { return context == expected }
            return context.hasSuffix(expected)
        }
        return matches(textBefore) || matches(typingContext)
    }

    /// Only replace the changed suffix. A lagging proxy can still report the text from
    /// before our last keystroke, so prefer the engine's shadow when it agrees with the run.
    private func replaceComposition(_ old: String, _ new: String, source: String) {
        let context = typingContext ?? ""
        let before = context.hasSuffix(old) ? context : (textBefore ?? "")
        guard before.hasSuffix(old) else {
            commitComposition()
            return
        }
        forgetTextAroundKeys()
        tokenTaps.removeAll()
        lastSpaceAt = nil
        let common = zip(old, new).prefix(while: ==).count
        let deleted = old.dropFirst(common)
        let inserted = String(new.dropFirst(common))
        let beforeRun = before.dropLast(old.count)
        rememberTypingContext(before: String(before.dropLast(deleted.count)), inserted: inserted)
        withOwnEdit {
            for _ in deleted { target.deleteBackward() }
            if !inserted.isEmpty { target.insertText(inserted) }
        }
        // Read back after insertion because this key may have replaced a selection.
        if new.isEmpty {
            composition = KeyboardComposition()
        } else {
            composition.beforeTail = String(beforeRun.suffix(KeyboardComposition.anchorLength))
            composition.afterText = target.documentContextAfterInput
            composition.documentIdentifier = target.documentIdentifier
        }
        typingLog?.edit("insert", [
            TypingLogField("deleted", .string(String(deleted))),
            TypingLogField("inserted", .string(inserted)),
            TypingLogField("src", .string(source))
        ])
        didEdit()
    }
}
