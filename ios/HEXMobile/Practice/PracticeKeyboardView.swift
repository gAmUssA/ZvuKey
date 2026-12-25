import SwiftUI

/// The extension's key plane without its app-group observers, clipboard, dictation or logging.
struct PracticeKeyboardView: UIViewRepresentable {
    let practice: KeyboardPractice
    let orientation: KeyboardOrientation

    func makeUIView(context: Context) -> PracticeKeys {
        PracticeKeys(practice: practice)
    }

    func updateUIView(_ view: PracticeKeys, context: Context) {
        view.configure(orientation: orientation, language: practice.language, model: practice.swipeModel)
    }

    static func dismantleUIView(_ view: PracticeKeys, coordinator: Void) {
        view.plane.cancelAllTouches()
        view.plane.engine.onChange = nil
    }
}

final class PracticeKeys: UIView {
    let plane: KeyboardKeyPlaneView
    private let practice: KeyboardPractice
    private var lastRevision = -1
    private var uppercase = false
    private var hints: [String: String] = [:]

    init(practice: KeyboardPractice) {
        self.practice = practice
        plane = KeyboardKeyPlaneView(engine: practice.engine)
        super.init(frame: .zero)
        addSubview(plane)
        plane.palette = FullKeyboardPalette(isDark: true)
        plane.keyHintsOnLeft = practice.keyHintsOnLeft
        practice.engine.onChange = { [weak self] in
            self?.plane.invalidateChanges()
            self?.updateAccessibleKeys()
        }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    func configure(orientation: KeyboardOrientation, language: KeyboardLanguage, model: TypingDecoderModel?) {
        let engine = practice.engine
        engine.orientation = orientation
        plane.spaceLabel = language.shortName
        if let model, plane.swipe == nil {
            plane.swipe = SwipeTyping(engine: engine, model: model)
        } else if model == nil, plane.swipe != nil {
            plane.swipe = nil
        }
        updateAccessibleKeys()
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        guard bounds.width > 0 else { return }
        plane.frame = bounds
        practice.engine.width = bounds.width
        updateAccessibleKeys()
    }

    // The plane draws glyphs directly. Give VoiceOver the same labels, frames and actions.
    private func updateAccessibleKeys() {
        let engine = practice.engine
        let outputs = engine.translitHints
        let keysChanged = lastRevision != engine.layoutRevision || uppercase != engine.isUppercase
        guard keysChanged || hints != outputs else { return }
        lastRevision = engine.layoutRevision
        uppercase = engine.isUppercase
        hints = outputs
        accessibilityElements = engine.layout.keys.compactMap { key -> PracticeKey? in
            let title: String
            switch key.kind {
            case .character: title = engine.keycapLabel(for: key)
            case .delete: title = String(localized: "Delete")
            case .shift: title = String(localized: "Shift")
            case .space: title = String(localized: "Space")
            case .returnKey: title = String(localized: "Return")
            case .layerSwitch(.keypad): title = String(localized: "Keypad")
            case .layerSwitch: title = key.label
            case .hex, .globe, .emoji, .dismiss: return nil
            }
            let item = PracticeKey(accessibilityContainer: self)
            item.accessibilityFrameInContainerSpace = key.frame
            item.accessibilityIdentifier = "practice.key.\(title.lowercased())"
            item.accessibilityLabel = title
            item.accessibilityValue = engine.russianOutput(for: key, translitHints: outputs)
            item.accessibilityTraits = .keyboardKey
            if key.kind == .space, engine.switchesLanguage {
                item.accessibilityCustomActions = [
                    UIAccessibilityCustomAction(name: String(localized: "Switch language")) { [weak practice] _ in
                        practice?.switchLanguage()
                        return true
                    }
                ]
            }
            item.activate = { [weak engine] in
                guard let engine else { return false }
                let center = CGPoint(x: key.frame.midX, y: key.frame.midY)
                engine.touchBegan(id: -1, at: center)
                engine.touchEnded(id: -1, at: center)
                return true
            }
            return item
        }
    }
}

private final class PracticeKey: UIAccessibilityElement {
    var activate: (() -> Bool)?
    override func accessibilityActivate() -> Bool { activate?() ?? false }
}
