@testable import HEX
import UIKit
import XCTest

extension QuickFixTests {
    func review(_ session: QuickFixSession) async throws -> QuickFixChecker.Result {
        let done = expectation(description: "Review ready")
        session.onChange = { [weak session] in
            if case .result = session?.phase { done.fulfill() }
        }
        session.tap()
        await fulfillment(of: [done], timeout: 3)
        session.onChange = nil
        guard case let .result(result) = session.phase else { throw QuickFixEdit.Unavailable.selectText }
        return result
    }

    @MainActor
    final class Editor: KeyboardTextTarget {
        var before: String
        var after: String
        var contentReads = 0
        var writes = 0
        var selection: String?
        var documentIdentifier: UUID? = UUID()
        var documentContextBeforeInput: String? { contentReads += 1; return before }
        var documentContextAfterInput: String? { contentReads += 1; return after }
        var selectedText: String? {
            get { contentReads += 1; return selection }
            set { selection = newValue }
        }

        var hasText: Bool { !before.isEmpty || !after.isEmpty || selection != nil }
        var isSecureTextEntry: Bool? = false
        var keyboardType: UIKeyboardType? = .default
        var returnKeyType: UIReturnKeyType? = .default
        var textContentType: UITextContentType?
        var autocapitalizationType: UITextAutocapitalizationType?
        var keyboardAppearance: UIKeyboardAppearance?
        var smartQuotesType: UITextSmartQuotesType?
        var smartDashesType: UITextSmartDashesType?

        init(_ before: String = "", selected: String? = nil, after: String = "") {
            self.before = before
            selection = selected
            self.after = after
        }

        func insertText(_ text: String) {
            writes += 1
            selection = nil
            before += text
        }

        func deleteBackward() {
            writes += 1
            XCTAssertNil(selection)
            if !before.isEmpty { before.removeLast() }
        }
    }
}
