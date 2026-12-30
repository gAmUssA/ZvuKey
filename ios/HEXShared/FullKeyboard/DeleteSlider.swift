import UIKit

/// The proxy can stop reporting text mid-gesture. Preview an immutable suffix and never type it back.
@MainActor
final class DeleteSlider {
    let touchID: Int
    let track: CGRect
    let knob: CGRect
    let step: CGFloat
    private let startX: CGFloat
    private let revision: Int
    private let document: UUID
    private let before: String
    private let after: String?
    private var lengths = [0]
    private(set) var isActive = false
    private(set) var travel: CGFloat = 0
    private(set) var words = 0

    var preview: String { String(before.suffix(lengths[words])) }

    static func allowed(in engine: FullKeyboardEngine) -> Bool {
        !engine.incognito && !engine.needsLiteralText && engine.field.takesWords &&
            !engine.layout.isNumberPad && !engine.didSwitchField &&
            (engine.target as? EmojiRoutedTarget)?.isSearching != true &&
            engine.target.documentIdentifier != nil && (engine.target.selectedText ?? "").isEmpty
    }

    init?(engine: FullKeyboardEngine, touchID: Int, startX: CGFloat) {
        let layout = engine.layout
        guard Self.allowed(in: engine), !engine.hostIsBehind,
              let key = layout.key(.delete),
              let document = engine.target.documentIdentifier,
              let before = engine.target.documentContextBeforeInput, !before.isEmpty else { return nil }
        let after = engine.target.documentContextAfterInput
        guard before.utf8.count <= 4096, (after?.utf8.count ?? 0) <= 4096 else { return nil }
        let edge = layout.split?.middle ?? 0
        let row = layout.keys.filter {
            $0.row == key.row && $0.frame.minX >= edge && $0.frame.maxX < key.frame.minX && $0.character != nil
        }
        guard let first = row.map(\.frame.minX).min() else { return nil }
        self.touchID = touchID
        self.startX = startX
        self.document = document
        self.before = before
        self.after = after
        revision = engine.layoutRevision
        knob = key.frame
        track = CGRect(x: first, y: knob.minY, width: knob.maxX - first, height: knob.height)
        step = max(1, layout.letterWidth)
    }

    private func sameField(_ engine: FullKeyboardEngine) -> Bool {
        revision == engine.layoutRevision && Self.allowed(in: engine) &&
            engine.target.documentIdentifier == document && engine.target.documentContextAfterInput == after
    }

    func matches(_ engine: FullKeyboardEngine) -> Bool {
        sameField(engine) && engine.target.documentContextBeforeInput == before
    }

    func move(to positionX: CGFloat) {
        let distance = min(knob.minX - track.minX, max(0, startX - positionX))
        guard isActive || distance >= step / 2 else { return }
        isActive = true
        travel = distance
        let wanted = Int(distance / step)
        while lengths.count <= wanted {
            let previous = lengths.last ?? 0
            let remaining = String(before.dropLast(previous))
            // Each character is a separate host call. Never cut a word to fit the limit.
            guard let count = DeleteWordSwipe.wordLength(before: remaining), previous + count <= 80 else { break }
            lengths.append(previous + count)
        }
        words = min(wanted, lengths.count - 1)
    }

    func finish(in engine: FullKeyboardEngine, at positionX: CGFloat) {
        guard matches(engine) else { return }
        guard isActive else {
            engine.deleteBackward()
            return
        }
        // A final sample can retract a selection, never add a word the user hasn't seen.
        let displayed = words
        move(to: positionX)
        let count = lengths[min(displayed, words)]
        guard count > 0 else { return }
        engine.commitComposition()
        engine.forgetTextAroundKeys()
        var expected = before
        engine.withOwnEdit {
            for _ in 0 ..< count {
                // A moving proxy window may expose more text to the left as each character goes.
                guard sameField(engine),
                      engine.target.documentContextBeforeInput?.hasSuffix(expected) == true else { break }
                engine.target.deleteBackward()
                expected.removeLast()
            }
        }
        guard expected != before, sameField(engine),
              expected.isEmpty || engine.target.documentContextBeforeInput?.hasSuffix(expected) == true else { return }
        engine.textDidChange()
        engine.autocorrect.noteDeleteAcrossCorrection(beforeDelete: before, afterDelete: engine.textBefore)
        engine.onEdit?()
    }
}

extension DeleteSlider {
    var thumb: CGRect { knob.offsetBy(dx: -travel, dy: 0) }

    func draw(in context: CGContext, palette: FullKeyboardPalette, radius: CGFloat) {
        context.saveGState()
        defer { context.restoreGState() }
        context.setAlpha(1)
        context.fillKeycap(track, fill: palette.functionFill, radius: radius)
        let end = knob.midX
        let marks = Int((knob.minX - track.minX) / step) * 2
        for index in 0 ... marks {
            let tickX = end - CGFloat(index) * step / 2
            let major = index.isMultiple(of: 2)
            let height = min(major ? 14.0 : 6.0, track.height * 0.46)
            let ink = major && index <= words * 2 ? palette.textBase : palette.textMuted
            let width: CGFloat = major ? 2 : 1
            let mark = CGRect(x: tickX - width / 2, y: track.midY - height / 2, width: width, height: height)
            context.fillKeycap(mark, fill: ink, radius: width / 2)
        }
        context.fillKeycap(thumb, fill: palette.keyFill, radius: radius)
    }
}

extension FullKeyboardView {
    func showDeletePreview(_ text: String?) {
        guard let text else {
            deletePreview?.attributedText = nil
            deletePreview?.removeFromSuperview()
            return
        }
        let label = deletePreview ?? UILabel()
        if label.superview == nil {
            label.isUserInteractionEnabled = true
            label.isAccessibilityElement = false
            label.textAlignment = .center
            label.lineBreakMode = .byTruncatingHead
            label.font = UIFontMetrics(forTextStyle: .body).scaledFont(
                for: .systemFont(ofSize: 17, weight: .medium), maximumPointSize: 23
            )
            label.frame = stripView.frame
            label.backgroundColor = palette.backdrop
            label.textColor = palette.textBase
            addSubview(label)
            deletePreview = label
        }
        let visible = text.map { $0.isNewline ? "↵" : $0.isWhitespace ? "·" : String($0) }.joined()
        label.attributedText = text.isEmpty
            ? NSAttributedString(string: String(localized: "Release to cancel"))
            : NSAttributedString(string: visible, attributes: [.strikethroughStyle: NSUnderlineStyle.single.rawValue])
    }
}
