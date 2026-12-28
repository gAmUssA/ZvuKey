import Foundation
import NaturalLanguage
import UIKit

/// The only boundary between Quick Fix and a host app. Context anchors stay here.
@MainActor
struct QuickFixEdit {
    enum Unavailable: Error {
        case selectText
        case tooLong
        case literal
    }

    let text: String
    let selected: Bool
    private let document: UUID
    private let before: String
    private let after: String
    private let leading: String
    private let trailing: String

    private static func eligible(_ target: KeyboardTextTarget) -> Bool {
        guard target.isSecureTextEntry != true, target.returnKeyType != .search,
              target.keyboardType == .default || target.keyboardType == .twitter,
              target.textContentType?.rawValue.isEmpty != false else { return false }
        return target.documentIdentifier != nil
    }

    static func offered(in target: KeyboardTextTarget) -> Bool {
        eligible(target) && target.hasText
    }

    /// Capture the expected span before insertion, including for an empty field.
    /// Only the transcript enters the checker. The host must echo the exact span
    /// and anchors before the keyboard can offer, apply or undo the edit.
    init(
        inserting text: String, into target: KeyboardTextTarget, context: DictationEditTracker.Context
    ) throws(Unavailable) {
        guard Self.eligible(target), let document = target.documentIdentifier,
              context.after?.first?.isWhitespace != false else { throw .selectText }
        try self.init(
            document: document, selected: false, span: text,
            prefix: context.before ?? "", suffix: context.after ?? ""
        )
    }

    init(capturing target: KeyboardTextTarget) throws(Unavailable) {
        guard Self.offered(in: target), let document = target.documentIdentifier else { throw .selectText }
        let selection = target.selectedText ?? ""
        let prefix = target.documentContextBeforeInput ?? ""
        let suffix = target.documentContextAfterInput ?? ""
        let selected = !selection.isEmpty
        let span: String
        if selected {
            span = selection
        } else {
            guard suffix.isEmpty || suffix.first?.isNewline == true ||
                    (suffix.first?.isWhitespace == true && Self.endsSentence(prefix)) else { throw .selectText }
            span = try Self.lastSentence(in: prefix)
        }
        try self.init(
            document: document, selected: selected, span: span,
            prefix: String(prefix.dropLast(selected ? 0 : span.count)), suffix: suffix
        )
    }

    private init(document: UUID, selected: Bool, span: String, prefix: String, suffix: String) throws(Unavailable) {
        self.document = document
        self.selected = selected
        guard QuickFixChecker.fits(span) else { throw .tooLong }
        text = span.trimmingCharacters(in: .whitespacesAndNewlines)
        guard text.contains(where: \.isLetter) else { throw .selectText }
        guard !QuickFixChecker.containsLiteral(text) else { throw .literal }
        leading = String(span.prefix(while: \.isWhitespace))
        trailing = String(span.suffix(span.count - text.count - leading.count))
        before = String(prefix.suffix(32))
        after = String(suffix.prefix(32))
    }

    private static func endsSentence(_ text: String) -> Bool {
        guard let last = text.last(where: { !$0.isWhitespace }) else { return false }
        return ".!?…".contains(last)
    }

    /// Never move the cursor to harvest more context. Refuse an overlong sentence instead
    /// of treating its trailing fragment as a sentence.
    private static func lastSentence(in prefix: String) throws(Unavailable) -> String {
        let window = String(prefix.suffix(QuickFixChecker.limit + 1))
        guard !window.isEmpty else { throw .selectText }
        let tokenizer = NLTokenizer(unit: .sentence)
        tokenizer.string = window
        let ranges = tokenizer.tokens(for: window.startIndex..<window.endIndex)
        guard let start = ranges.last?.lowerBound else { throw .selectText }
        let span = String(window[start...])
        // The tokenizer can join a lowercase Russian chat draft to a preceding sentence.
        // Allow a full word before the period, never initials, short forms or a literal.
        guard span.contains(". "), !QuickFixChecker.containsLiteral(span), QuickFixChecker.language(of: span) == "ru",
              let last = span.lastIndex(where: \.isLetter), let dot = span[..<last].lastIndex(of: ".") else {
            return span
        }
        let word = span[..<dot].reversed().prefix(while: \.isLetter).reversed()
        let tail = span[span.index(after: dot)...]
        let draft = tail.drop(while: { $0 == " " })
        guard word.count >= 4, word.last?.isLowercase == true,
              !["напр", "проф", "прим", "акад"].contains(String(word).lowercased()),
              tail.first == " ", draft.first?.isLowercase == true else { return span }
        return String(draft)
    }

    func belongs(to target: KeyboardTextTarget) -> Bool {
        Self.eligible(target) && target.documentIdentifier == document
    }

    func matches(_ target: KeyboardTextTarget, applied: String? = nil) -> Bool {
        // Check the field *before* reading a selection or either side of the cursor.
        guard belongs(to: target), target.hasText else { return false }
        let selection = target.selectedText ?? ""
        let prefix = target.documentContextBeforeInput ?? ""
        let suffix = target.documentContextAfterInput ?? ""
        let span = leading + (applied ?? text) + trailing
        let rangeSelected = selected && applied == nil
        let expected = before + (rangeSelected ? "" : span)
        return selection.utf8.elementsEqual((rangeSelected ? span : "").utf8)
            && suffix.prefix(32).utf8.elementsEqual(after.utf8)
            && prefix.suffix(expected.count).utf8.elementsEqual(expected.utf8)
            && (before.count == 32 || prefix.count == expected.count)
    }

    /// UIKit replaces a native selection in one operation. At a caret it can only delete
    /// backward, so preserve the longest unchanged prefix, by whole graphemes.
    func replace(in target: KeyboardTextTarget, with correction: String, undo: Bool) -> Bool {
        guard matches(target, applied: undo ? correction : nil) else { return false }
        let old = leading + (undo ? correction : text) + trailing
        let new = leading + (undo ? text : correction) + trailing
        if selected && !undo {
            target.insertText(new)
        } else {
            let common = zip(old, new).prefix { String($0).utf8.elementsEqual(String($1).utf8) }.count
            for _ in old.dropFirst(common) { target.deleteBackward() }
            let insert = String(new.dropFirst(common))
            if !insert.isEmpty { target.insertText(insert) }
        }
        return true
    }
}
