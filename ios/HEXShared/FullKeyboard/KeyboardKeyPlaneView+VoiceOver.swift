import UIKit

extension KeyboardKeyPlaneView {
    func makeKeyboardElements() -> [KeyboardAccessibilityKey] {
        var keys = engine.layout.keys.filter { $0.kind != .hex && $0.kind != .globe }
        // A mirrored keypad is two complete pads. On a split letter page each row spans both halves.
        if !engine.layout.isNumberPad {
            keys.sort { ($0.row, $0.frame.minX) < ($1.row, $1.frame.minX) }
        }
        return keys.map { KeyboardAccessibilityKey(key: $0, plane: self) }
    }
}

final class KeyboardAccessibilityKey: UIAccessibilityElement {
    private weak var plane: KeyboardKeyPlaneView?
    private let key: KeyboardKey
    private let revision: Int

    init(key: KeyboardKey, plane: KeyboardKeyPlaneView) {
        self.plane = plane
        self.key = key
        revision = plane.engine.layoutRevision
        super.init(accessibilityContainer: plane)
        accessibilityFrameInContainerSpace = key.frame
        if let text = key.character, text.contains(where: \.isLetter) {
            let language = plane.engine.layout.language
            let spoken: KeyboardLanguage = language == .russianTranslit ? .english : language
            accessibilityLanguage = spoken.inputModeLanguage
        }
    }

    private var current: KeyboardKeyPlaneView? {
        guard let plane, plane.engine.layoutRevision == revision else { return nil }
        return plane
    }

    private var ready: KeyboardKeyPlaneView? {
        guard let plane = current, plane.engine.touches.isEmpty, !plane.engine.isSwiping,
              !plane.engine.selectionActionsShown, !plane.engine.isSelectionActive,
              !plane.engine.isTrackpadActive, !plane.engine.didSwitchField else { return nil }
        var ancestor: UIView? = plane
        while let view = ancestor {
            guard !view.isHidden, view.alpha > 0, !view.accessibilityElementsHidden,
                  view.isUserInteractionEnabled else { return nil }
            ancestor = view.superview
        }
        return plane
    }

    override var accessibilityLabel: String? {
        get {
            guard let plane = current else { return nil }
            switch key.kind {
            case .character:
                if plane.engine.isUppercase, let shifted = key.shifted,
                   plane.engine.layout.metrics.pad?.isDocked == true { return shifted }
                return plane.engine.keycapLabel(for: key)
            case .shift: return String(localized: "Shift")
            case .delete: return String(localized: "Delete")
            case .space: return String(localized: "Space")
            case .returnKey: return plane.returnStyle.accessibilityLabel
            case .layerSwitch(.letters): return String(localized: "Letters")
            case .layerSwitch(.numbers): return String(localized: "Numbers")
            case .layerSwitch(.symbols): return String(localized: "Symbols")
            case .layerSwitch(.keypad): return String(localized: "Keypad")
            case .emoji: return String(localized: "Emoji")
            case .dismiss: return String(localized: "Hide keyboard")
            case .hex, .globe: return nil
            }
        }
        set { super.accessibilityLabel = newValue }
    }

    override var accessibilityTraits: UIAccessibilityTraits {
        get {
            var traits: UIAccessibilityTraits = .keyboardKey
            guard let plane = current else { return [.keyboardKey, .notEnabled] }
            if key.kind == .returnKey, !plane.returnIsEnabled { traits.insert(.notEnabled) }
            if key.kind == .shift, plane.engine.isUppercase { traits.insert(.selected) }
            return traits
        }
        set { super.accessibilityTraits = newValue }
    }

    override var accessibilityValue: String? {
        get {
            guard let plane = current else { return nil }
            switch key.kind {
            case .space:
                // On a single-layout keyboard the visible caption can name the dictation language.
                return plane.engine.layout.isNumberPad ? nil : plane.engine.layout.language.displayName
            case .shift:
                if plane.engine.shift.state == .locked { return String(localized: "Caps Lock") }
                return plane.engine.isUppercase ? String(localized: "On") : String(localized: "Off")
            case .character where plane.engine.transliteratesRussian && !key.isNumberRow:
                let output = plane.engine.displayLabel(for: key)
                return output == accessibilityLabel ? nil : output
            default: return nil
            }
        }
        set { super.accessibilityValue = newValue }
    }

    override var accessibilityAttributedValue: NSAttributedString? {
        get {
            guard let value = accessibilityValue else { return nil }
            guard key.character != nil else { return NSAttributedString(string: value) }
            return NSAttributedString(string: value, attributes: [
                .accessibilitySpeechLanguage: KeyboardLanguage.russian.inputModeLanguage
            ])
        }
        set { super.accessibilityAttributedValue = newValue }
    }

    override var accessibilityCustomActions: [UIAccessibilityCustomAction]? {
        get {
            let options = alternatives
            guard !options.isEmpty else { return nil }
            return options.map { action in
                UIAccessibilityCustomAction(name: action.name) { [weak self] _ in
                    self?.activate(action) ?? false
                }
            }
        }
        set { super.accessibilityCustomActions = newValue }
    }

    override func accessibilityActivate() -> Bool {
        guard let plane = ready, key.kind != .returnKey || plane.returnIsEnabled else { return false }
        let engine = plane.engine
        let point = CGPoint(x: key.frame.midX, y: key.frame.midY)
        plane.onKeyDown?(key.kind)
        if key.character != nil {
            // A spoken letter is exact. Don't retarget it or train touch offsets on a synthetic center.
            engine.liftedSpaceCursor = nil
            engine.lastKeyTouchAt = engine.clock()
            engine.commitCharacter(key, at: point)
            engine.onChange?()
        } else {
            engine.touchBegan(id: -1, at: point, recordsTap: false)
            engine.touchEnded(id: -1, at: point)
        }
        announceLayoutChange(in: engine)
        return true
    }

    private func announceLayoutChange(in engine: FullKeyboardEngine) {
        if engine.layoutRevision != revision, UIAccessibility.isVoiceOverRunning {
            UIAccessibility.post(notification: .layoutChanged, argument: nil)
        }
    }
}

extension KeyboardAccessibilityKey {
    enum Alternative: Equatable {
        case nextLanguage, previousLanguage, capsLock, deleteWord
        case accent(String), secondary(String)

        var name: String {
            switch self {
            case .nextLanguage: String(localized: "Next language")
            case .previousLanguage: String(localized: "Previous language")
            case .capsLock: String(localized: "Caps Lock")
            case .deleteWord: String(localized: "Delete previous word")
            case let .accent(text), let .secondary(text): text
            }
        }
    }

    private var alternatives: [Alternative] {
        guard let engine = current?.engine, !engine.layout.isNumberPad else { return [] }
        if key.kind == .space, engine.switchesLanguage, engine.onLanguageSwipe != nil {
            return [.nextLanguage, .previousLanguage]
        }
        if key.kind == .shift, engine.shift.state != .locked { return [.capsLock] }
        if key.kind == .delete, current?.deleteSliderEnabled == true {
            return DeleteSlider.allowed(in: engine) && engine.target.hasText ? [.deleteWord] : []
        }
        guard let character = key.character, !engine.needsLiteralText else { return [] }
        let layout = engine.layout
        var actions: [Alternative] = []
        if let hint = key.hint, engine.flicksHints || layout.language == .english {
            actions.append(.secondary(hint))
        } else if let flick = key.flick, KeyboardFlicks.isEnabled {
            actions.append(.secondary(flick))
        }
        let held = AccentCatalog.options(
            for: engine.heldBase(character), uppercase: engine.isUppercase,
            language: layout.language, letters: layout.letters
        )
        let typed = engine.displayLabel(for: key)
        for option in held ?? [] where option != typed && !actions.contains(.secondary(option)) {
            actions.append(.accent(option))
        }
        return actions
    }

    func activate(_ action: Alternative) -> Bool {
        guard let plane = ready, alternatives.contains(action) else { return false }
        let engine = plane.engine
        switch action {
        case .nextLanguage, .previousLanguage:
            engine.onLanguageSwipe?(action == .nextLanguage ? 1 : -1)
        case .capsLock:
            engine.shift.lock()
        case .deleteWord:
            guard let slider = DeleteSlider(engine: engine, touchID: -1, startX: key.frame.midX) else { return false }
            let oneWord = key.frame.midX - 1.1 * slider.step
            slider.move(to: oneWord)
            guard slider.words == 1 else { return false }
            slider.finish(in: engine, at: oneWord)
        case let .accent(text):
            engine.commitAccentSelection(text)
        case let .secondary(text):
            engine.typeSecondary(text, source: "hint")
        }
        engine.onChange?()
        announceLayoutChange(in: engine)
        return true
    }
}
