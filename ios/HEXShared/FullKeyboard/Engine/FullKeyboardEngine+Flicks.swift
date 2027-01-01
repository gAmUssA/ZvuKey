import CoreGraphics

enum KeyboardSymbolGesture: Hashable {
    case hold, flick
}

/// Only the practice field needs the originating key and gesture, including on rollover.
@MainActor
protocol KeyboardSymbolTarget: KeyboardTextTarget {
    func didTypeSymbol(_ key: KeyboardKey, symbol: String, using gesture: KeyboardSymbolGesture)
}

/// Key flicks (`KeyboardFlicks`): a key pulled down types the character over its letter on a
/// docked iPad, and its corner hint (`KeyboardHints`) on an iPhone.
@MainActor
extension FullKeyboardEngine {
    /// A move of a key that flicks: once the finger has gone down more than across, the touch
    /// keeps its key (no slide to the key below, no swipe) and its pull is tracked. False for
    /// every other touch, which moves as before.
    func moveFlick(_ touch: inout ActiveTouch, id: Int, to point: CGPoint) -> Bool {
        guard KeyboardFlicks.isEnabled, layout.metrics.pad?.isDocked == true, !touch.committed,
              touch.key.flick != nil, activeAccentMenu == nil else { return false }
        let vertical = point.y - touch.startPoint.y
        let horizontal = abs(point.x - touch.startPoint.x)
        if touch.flick == nil {
            guard vertical > 4, vertical > horizontal else { return false }
        }
        let progress = KeyboardFlicks.progress(pull: vertical)
        guard progress != touch.flick else {
            touches[id] = touch
            return true
        }
        touch.flick = progress
        touches[id] = touch
        onChange?()
        return true
    }

    /// iPhone: whether letting go at `point` types the corner hint of the key pressed. Only a
    /// short, steep pull: `SwipeTyping` takes a longer one first, and anything else moves,
    /// slides and types as it would without flicks.
    func flicksHint(_ touch: ActiveTouch, at point: CGPoint) -> Bool {
        guard flicksHints, layout.metrics.pad == nil, layerState.layer == .letters, !touch.committed,
              activeAccentMenu == nil, touch.hintKey?.hint != nil,
              !(slidesToDelete && layout.hitTest(point)?.kind == .delete) else { return false }
        let pull = point.y - touch.downPoint.y
        return pull >= KeyboardFlicks.hintPull
            && pull >= KeyboardFlicks.hintSlope * abs(point.x - touch.downPoint.x)
            && pull <= layout.swipePitch * SwipeTyping.midWordThreshold
    }

    /// Shows the hint while the pull would type it, and gives the key back once it wouldn't.
    func moveHintFlick(_ touch: inout ActiveTouch, id: Int, to point: CGPoint) -> Bool {
        guard flicksHint(touch, at: point), let key = touch.hintKey else {
            if touch.hintKey != nil, touch.flick != nil {
                touch.flick = nil
                touches[id] = touch
                onChange?()
            }
            return false
        }
        let shown = touch.flick != nil
        touch.key = key
        touch.flick = 1
        touches[id] = touch
        if !shown { onChange?() }
        return true
    }

    /// The hint in the pressed key's pop-up while a pull would type it.
    var flickPreview: String? {
        touches.values.first { $0.flick != nil && $0.key.kind == previewKey?.kind }?.hintKey?.hint
    }

    /// Letting go of a pulled key: past half way, its character goes in as a typed one (as a
    /// slide from 123 does: a mark after a word corrects it, a digit is just a digit). False
    /// otherwise, and the letter goes in.
    func commitFlick(_ touch: ActiveTouch) -> Bool {
        guard let progress = touch.flick, progress >= KeyboardFlicks.commitProgress,
              let character = touch.key.flick ?? touch.hintKey?.hint else { return false }
        typingLog?.ui("flick", [
            TypingLogField("key", .string(touch.key.label)), TypingLogField("chosen", .string(character))
        ])
        commitSymbol(character, on: touch.key, using: .flick)
        return true
    }

    func commitSymbol(_ symbol: String, on key: KeyboardKey, using gesture: KeyboardSymbolGesture) {
        typeSecondary(symbol, source: gesture == .hold ? "hint" : "flick")
        (target as? KeyboardSymbolTarget)?.didTypeSymbol(key, symbol: symbol, using: gesture)
    }

    /// A key's second character, pulled (a flick) or picked from its held callout (Jex's Gboard
    /// hint, `KeyboardHints`): it goes in as a typed one, as a slide from 123 does (a mark after a
    /// word corrects it, a digit is just a digit).
    func typeSecondary(_ character: String, source: String) {
        if dropsSuggestionSpace(before: character) || !correctWord(endingWith: character) {
            insert(character, source: source)
        }
        if layerState.layer == .letters { shift.didType() }
        refreshAutoCapitalization()
        logState("typed")
    }
}
