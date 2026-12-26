import UIKit
import XCTest
@testable import HEX

/// The space bar's cursor, driven through `FullKeyboardEngine` against a real `UITextView` that
/// answers as a keyboard's proxy does.
@MainActor
final class SpaceCursorProbeTests: XCTestCase {
    /// The default cursor must cross a hard line break even when the proxy returns nil for
    /// the empty side at the paragraph boundary. Test both a new install and the Labs migration.
    func testDefaultSpaceCursorDragsVerticallyAfterFreshInstallAndRetiredLabsUpgrade() async throws {
        let window = try XCTUnwrap(
            UIApplication.shared.connectedScenes.compactMap { ($0 as? UIWindowScene)?.windows.first }.first
        )
        for upgrade in [false, true] {
            let suite = "DefaultSpaceCursor-\(UUID().uuidString)"
            let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
            defer { defaults.removePersistentDomain(forName: suite) }
            let settings = FullKeyboardSettings(defaults: defaults)
            if upgrade {
                settings.trackpad2D = true
                settings.trackpadHaptics = true
            }
            RetiredLabs.applyOnce(to: defaults)

            let host = TextViewHost(
                window: window, frame: CGRect(x: 0, y: 0, width: 290, height: 160),
                latency: 0.01, configure: { $0.text = "First!\nMiddle\nThird!" }, caret: 9
            )
            defer { host.tearDown() }
            host.nilForEmptyContext = true
            let keyboard = FullKeyboardView(model: KeyboardViewModel(), target: host)
            keyboard.syncSettings(settings)
            let engine = keyboard.engine
            XCTAssertFalse(engine.trackpad2D)
            host.onEcho = { [weak keyboard] in keyboard?.textDidChange() }
            let space = try XCTUnwrap(engine.layout.key(.space)).frame
            let origin = CGPoint(x: space.midX, y: space.midY)
            engine.touchBegan(id: 1, at: origin)
            engine.holdSpace(forTouch: 1)
            XCTAssertTrue(engine.isTrackpadActive)
            try await pump(0.1)

            let below = CGPoint(x: origin.x, y: origin.y + 25)
            engine.touchMoved(id: 1, to: below)
            try await pump(0.5)
            XCTAssertEqual(host.caret, 16, "Down must reach the same column (upgrade=\(upgrade))")
            engine.touchMoved(id: 1, to: origin)
            try await pump(0.5)
            engine.touchEnded(id: 1, at: origin)
            XCTAssertEqual(host.caret, 9, "Up must return to the original column (upgrade=\(upgrade))")
            XCTAssertEqual(host.sent.compactMap(\.caretAfter), [13, 14, 16, 14, 13, 9])
            XCTAssertTrue(host.sent.allSatisfy { $0.inFlightAtSend == 0 && !$0.ignored })
        }
    }

    /// Lets the main actor deliver the host's answers while the test waits.
    private func pump(_ seconds: TimeInterval) async throws {
        try await Task.sleep(for: .seconds(seconds))
    }
}

/// A host field as a keyboard's proxy sees it.
@MainActor
class ProbeHost: KeyboardTextTarget {
    struct Move {
        var inFlightAtSend: Int
        var caretAfter: Int?
        var ignored = false
    }

    let latency: TimeInterval
    var onEcho: (() -> Void)?
    var nilForEmptyContext = false
    private(set) var sent: [Move] = []
    private var inFlight = 0

    init(latency: TimeInterval) {
        self.latency = latency
    }

    /// The whole text and the caret, in UTF-16 units, as the host has them now.
    var text: NSString { "" }
    var caret: Int { 0 }
    func setCaret(_ caret: Int, done: @escaping () -> Void) { done() }
    func tearDown() {}

    var documentContextBeforeInput: String? {
        let found = text.range(of: "\n", options: .backwards, range: NSRange(location: 0, length: caret))
        let start = found.location == NSNotFound ? 0 : found.location + 1
        if nilForEmptyContext, start == caret { return nil }
        return text.substring(with: NSRange(location: start, length: caret - start))
    }

    var documentContextAfterInput: String? {
        let rest = NSRange(location: caret, length: text.length - caret)
        let found = text.range(of: "\n", range: rest)
        let end = found.location == NSNotFound ? text.length : found.location
        if nilForEmptyContext, end == caret { return nil }
        return text.substring(with: NSRange(location: caret, length: end - caret))
    }

    var hasText: Bool { text.length > 0 }
    var autocapitalizationType: UITextAutocapitalizationType? { .sentences }
    var keyboardType: UIKeyboardType? { .default }
    var returnKeyType: UIReturnKeyType? { .default }
    var keyboardAppearance: UIKeyboardAppearance? { .default }
    var smartQuotesType: UITextSmartQuotesType? { .default }
    var smartDashesType: UITextSmartDashesType? { .default }
    func insertText(_ text: String) {}
    func deleteBackward() {}

    /// As the proxy: the move lands after the IPC hop, from wherever the host's caret is then;
    /// one past the text's start or end is ignored and never answered.
    func adjustTextPosition(byCharacterOffset offset: Int) {
        let index = sent.count
        sent.append(Move(inFlightAtSend: inFlight))
        inFlight += 1
        DispatchQueue.main.asyncAfter(deadline: .now() + latency) { [weak self] in
            guard let self else { return }
            let target = self.caret + offset
            guard target >= 0, target <= self.text.length else {
                self.inFlight -= 1
                self.sent[index].ignored = true
                return
            }
            self.setCaret(target) {
                self.inFlight -= 1
                self.sent[index].caretAfter = self.caret
                self.onEcho?()
            }
        }
    }
}

/// A UITextView in the test host's window.
@MainActor
final class TextViewHost: ProbeHost {
    let view: UITextView

    init(window: UIWindow, frame: CGRect, latency: TimeInterval, configure: (UITextView) -> Void, caret: Int) {
        view = UITextView(frame: frame)
        super.init(latency: latency)
        configure(view)
        window.addSubview(view)
        view.layoutIfNeeded()
        view.selectedRange = NSRange(location: caret, length: 0)
    }

    override var text: NSString { view.textStorage.string as NSString }
    override var caret: Int { view.selectedRange.location }

    override func setCaret(_ caret: Int, done: @escaping () -> Void) {
        view.selectedRange = NSRange(location: caret, length: 0)
        done()
    }

    override func tearDown() { view.removeFromSuperview() }
}
