import UIKit

/// One number pad key for VoiceOver. The plane draws its keys, so it has no views to read.
final class KeypadAccessibilityKey: UIAccessibilityElement {
    var press: (() -> Void)?

    override func accessibilityActivate() -> Bool {
        guard let press else { return false }
        press()
        return true
    }
}

extension KeyboardKeyPlaneView {
    /// The pad's keys in reading order, a whole pad at a time; nil on every other page. The
    /// dictation key and iOS's globe button are views of their own.
    func makeKeypadElements() -> [KeypadAccessibilityKey]? {
        guard engine.layout.isNumberPad else { return nil }
        return engine.layout.keys.compactMap { key in
            let label: String
            switch key.kind {
            case .character(let text): label = text
            case .delete: label = String(localized: "Delete")
            case .space: label = String(localized: "Space")
            case .returnKey: label = String(localized: "Return")
            case .layerSwitch: label = String(localized: "Letters")
            case .shift, .hex, .globe, .emoji, .dismiss: return nil
            }
            let element = KeypadAccessibilityKey(accessibilityContainer: self)
            element.accessibilityLabel = label
            element.accessibilityTraits = .keyboardKey
            element.accessibilityFrameInContainerSpace = key.frame
            element.press = { [weak self] in
                let sample = TypingLogTouchSample(
                    point: CGPoint(x: key.frame.midX, y: key.frame.midY),
                    timestamp: ProcessInfo.processInfo.systemUptime
                )
                self?.began(id: -1, sample: sample)
                self?.ended(id: -1, sample: sample)
            }
            return element
        }
    }
}
