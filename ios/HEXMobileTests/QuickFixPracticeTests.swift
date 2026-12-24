import SwiftUI
import XCTest
@testable import HEX

final class QuickFixPracticeTests: XCTestCase {
    @MainActor
    func testPracticeTextStaysAboveDifferentKeyboardHeights() async throws {
        let scene = try XCTUnwrap(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let window = UIWindow(windowScene: scene)
        let page = QuickFixSettings(downloads: RussianGrammarDownload(pack: nil))
        let host = UIHostingController(rootView: page.dynamicTypeSize(.large))
        let parent = QuickFixPanelContainer()
        window.rootViewController = parent
        window.isHidden = false
        defer { window.isHidden = true }
        await fulfillment(of: [parent.visible], timeout: 3)
        parent.addChild(host)
        host.view.frame = parent.view.bounds
        parent.view.addSubview(host.view)
        host.didMove(toParent: parent)

        // Mimic opening Apple's keyboard, switching to a taller extension, then dismissing it.
        for height in [280, 345, 0] {
            host.additionalSafeAreaInsets.bottom = CGFloat(height)
            window.layoutIfNeeded()
            host.view.layoutIfNeeded()
            let editor = try XCTUnwrap(textInput(in: host.view))
            let frame = editor.convert(editor.bounds, to: host.view)
            let safe = host.view.safeAreaLayoutGuide.layoutFrame
            XCTAssertFalse(frame.isEmpty)
            XCTAssertGreaterThanOrEqual(frame.minY, safe.minY)
            XCTAssertLessThanOrEqual(frame.maxY, safe.maxY)
        }
    }

    @MainActor private func textInput(in view: UIView) -> UIView? {
        if view is UITextInput { return view }
        for child in view.subviews {
            if let editor = textInput(in: child) { return editor }
        }
        return nil
    }
}
