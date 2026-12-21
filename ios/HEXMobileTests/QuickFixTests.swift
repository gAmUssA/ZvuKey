import UIKit
import XCTest
@testable import HEX

@MainActor
final class QuickFixTests: XCTestCase {
    private let offline = QuickFixChecker { _, _ in nil }

    func testNoAutomaticCheckOrChangeWhileTyping() {
        let field = Editor()
        let session = QuickFixSession(target: field, checker: offline)
        for letter in "She go home." {
            field.before.append(letter)
            session.refresh()
        }
        XCTAssertTrue(session.offered)
        XCTAssertEqual(session.phase, .idle)
        XCTAssertEqual(field.contentReads, 0)
        XCTAssertEqual(field.writes, 0)
    }

    func testCredentialAndLiteralFieldsNeverReadText() {
        let field = Editor("She go home.")
        let session = QuickFixSession(target: field, checker: offline)
        func assertProtected(file: StaticString = #filePath, line: UInt = #line) {
            session.refresh()
            session.tap()
            XCTAssertFalse(session.offered, file: file, line: line)
            XCTAssertEqual(session.phase, .idle, file: file, line: line)
            XCTAssertEqual(field.contentReads, 0, file: file, line: line)
        }

        field.isSecureTextEntry = true
        assertProtected()
        field.isSecureTextEntry = false
        for type in TypingLogPrivacy.skippedContentTypes.union([.username, .emailAddress, .URL, .telephoneNumber]) {
            field.textContentType = type
            assertProtected()
        }
        field.textContentType = nil
        for type in [UIKeyboardType.emailAddress, .URL, .webSearch, .asciiCapable, .decimalPad, .numberPad, .phonePad] {
            field.keyboardType = type
            assertProtected()
        }
        field.keyboardType = .default
        field.returnKeyType = .search
        assertProtected()
        field.returnKeyType = .default
        field.documentIdentifier = nil
        assertProtected()
    }

    func testOnlyLastSentenceEntersCheckerAndApplyAndUndoKeepWhitespace() async throws {
        let field = Editor("Other text stays here.  I has a ticket.  ", after: "\nNext line")
        let session = QuickFixSession(target: field, checker: QuickFixChecker { text, language in
            XCTAssertEqual(text, "I has a ticket.")
            XCTAssertEqual(language, "en")
            return "I have a ticket."
        })
        let result = try await review(session)
        XCTAssertEqual(result.correction, "I have a ticket.")
        XCTAssertEqual(result.source, .onDeviceModel)
        XCTAssertEqual(field.writes, 0)
        session.apply()
        XCTAssertEqual(field.before, "Other text stays here.  I have a ticket.  ")
        XCTAssertEqual(field.after, "\nNext line")
        XCTAssertEqual(session.phase, .applied)
        session.tap()
        XCTAssertEqual(field.before, "Other text stays here.  I has a ticket.  ")
        XCTAssertEqual(session.phase, .idle)
        XCTAssertNil(session.edit)
    }

    func testNativeSelectionIsReplacedOnceAndCanBeUndone() async throws {
        let field = Editor("До ", selected: " Они идет домой. ", after: "После")
        let session = QuickFixSession(target: field, checker: offline)
        let result = try await review(session)
        XCTAssertEqual(result.correction, "Они идут домой.")
        XCTAssertEqual(field.writes, 0)
        session.apply()
        XCTAssertEqual(field.writes, 1)
        XCTAssertEqual(field.before, "До  Они идут домой. ")
        XCTAssertEqual(field.after, "После")
        session.tap()
        XCTAssertEqual(field.before, "До  Они идет домой. ")
        XCTAssertEqual(field.after, "После")
    }

    func testWordChoicesArePreviewsUntilAppliedAndUndoRestoresTheSelection() async throws {
        let field = Editor("Он ", selected: "чесный", after: " человек.")
        let session = QuickFixSession(target: field, checker: offline)
        let result = try await review(session)
        XCTAssertTrue(result.choices.contains("честный"))
        let alternative = try XCTUnwrap(result.choices.first { $0 != result.correction })
        session.preview(alternative)
        guard case .result(let changed) = session.phase else { return XCTFail("Review closed") }
        XCTAssertEqual(changed.correction, alternative)
        XCTAssertEqual(changed.choices, result.choices)
        session.preview("честный")
        session.preview("подмена")
        XCTAssertEqual(field.writes, 0)
        XCTAssertEqual(field.selection, "чесный")
        session.apply()
        XCTAssertEqual(field.writes, 1)
        XCTAssertEqual(field.before, "Он честный")
        session.tap()
        XCTAssertEqual(field.before, "Он чесный")
        XCTAssertEqual(field.after, " человек.")
    }

    func testSelectingASpellingAfterDocumentChangeCannotApply() async throws {
        let field = Editor("карова")
        let session = QuickFixSession(target: field, checker: offline)
        let result = try await review(session)
        let word = try XCTUnwrap(result.choices.first)
        field.documentIdentifier = UUID()
        session.preview(word)
        session.apply()
        XCTAssertEqual(session.phase, .idle)
        XCTAssertEqual(field.writes, 0)
    }

    func testDismissalAndUnchangedResultNeverWrite() async throws {
        let field = Editor("They is late.")
        let session = QuickFixSession(target: field, checker: offline)
        _ = try await review(session)
        session.dismiss()
        session.apply()
        XCTAssertNil(session.edit)
        field.before = "They are late."
        let result = try await review(session)
        XCTAssertNil(result.correction)
        session.apply()
        XCTAssertEqual(field.writes, 0)
    }

    func testRefusesOversizeSpansAndMidWordCursor() {
        let long = String(repeating: "x", count: QuickFixChecker.limit + 1)
        for field in [Editor(long), Editor("Before. ", selected: long), Editor("Some", after: "thing"),
                      Editor("Some", after: " more text"), Editor("Visit example.com."), Editor("👀")] {
            let session = QuickFixSession(target: field, checker: offline)
            session.tap()
            guard case .unavailable = session.phase else { return XCTFail("Expected safe refusal") }
            XCTAssertNil(session.edit)
            session.apply()
            XCTAssertEqual(field.writes, 0)
        }
    }

    func testApplyRevalidatesEvenWhenHostSentNoCallback() async throws {
        let changes: [(Editor) -> Void] = [
            { $0.documentIdentifier = UUID() }, { $0.isSecureTextEntry = true },
            { $0.before = "Different " }, { $0.after = " changed" },
            { $0.selectedText = "They are here." }, { $0.selectedText = nil }
        ]
        for change in changes {
            let field = Editor("Before ", selected: "They is late.", after: " End")
            let session = QuickFixSession(target: field, checker: offline)
            _ = try await review(session)
            change(field)
            let reads = field.contentReads
            session.apply()
            if field.isSecureTextEntry == true { XCTAssertEqual(field.contentReads, reads) }
            XCTAssertEqual(field.writes, 0)
            XCTAssertEqual(session.phase, .idle)
        }
    }

    func testUndoWillNotTouchChangedTextOrAReplacementField() async throws {
        let changes: [(Editor) -> Void] = [
            { $0.before += "!" }, { $0.after = " New" }, { $0.selectedText = "something" },
            { $0.documentIdentifier = UUID() }, { $0.textContentType = .username }
        ]
        for change in changes {
            let field = Editor("They is late.")
            let session = QuickFixSession(target: field, checker: offline)
            _ = try await review(session)
            session.apply()
            let writes = field.writes
            change(field)
            session.tap()
            XCTAssertEqual(field.writes, writes)
            XCTAssertEqual(session.phase, .idle)
        }
    }

    func testDismissingOrMovingTheCursorCancelsInFlightWork() async {
        for move in [false, true] {
            let started = expectation(description: "Model started")
            let cancelled = expectation(description: "Model cancelled")
            let checker = QuickFixChecker { _, _ in
                started.fulfill()
                do { try await Task.sleep(for: .seconds(30)) } catch { cancelled.fulfill() }
                return "They are late."
            }
            let field = Editor("They is late.")
            let session = QuickFixSession(target: field, checker: checker)
            session.tap()
            XCTAssertEqual(session.phase, .checking)
            await fulfillment(of: [started], timeout: 2)
            if move {
                field.before = "They is"
                field.after = " late."
                session.refresh()
            } else {
                session.dismiss()
            }
            await fulfillment(of: [cancelled], timeout: 2)
            XCTAssertEqual(session.phase, .idle)
            XCTAssertNil(session.edit)
            XCTAssertEqual(field.writes, 0)
        }
    }

    func testGraphemesAndSurroundingTextSurviveApplyAndUndo() async throws {
        let text = "I has a ticket. 👋🏽"
        let field = Editor("Café ☕️. ", selected: text, after: " End.")
        let session = QuickFixSession(target: field, checker: offline)
        _ = try await review(session)
        session.apply()
        XCTAssertEqual(field.before, "Café ☕️. I have a ticket. 👋🏽")
        session.tap()
        XCTAssertEqual(field.before, "Café ☕️. " + text)
        XCTAssertEqual(field.after, " End.")
    }

    func testOverlongEarlierSentenceDoesNotHideShortFinalSentence() throws {
        let earlier = String(repeating: "x", count: 400)
        let field = Editor(earlier + ". Я хочу учится.")
        let edit = try QuickFixEdit(capturing: field)
        XCTAssertEqual(edit.text, "Я хочу учится.")
        XCTAssertTrue(edit.matches(field))
    }

    private func review(_ session: QuickFixSession) async throws -> QuickFixChecker.Result {
        let done = expectation(description: "Review ready")
        session.onChange = { [weak session] in
            if case .result = session?.phase { done.fulfill() }
        }
        session.tap()
        await fulfillment(of: [done], timeout: 3)
        session.onChange = nil
        guard case .result(let result) = session.phase else { throw QuickFixEdit.Unavailable.selectText }
        return result
    }
}

@MainActor
private final class Editor: KeyboardTextTarget {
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
        self.selection = selected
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
