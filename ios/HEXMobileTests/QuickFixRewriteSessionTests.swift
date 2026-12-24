@testable import HEX
import UIKit
import XCTest

extension QuickFixTests {
    private func rewriteChecker(
        _ generator: @escaping QuickFixRewrite.Generator
    ) -> QuickFixChecker {
        QuickFixChecker(russian: RussianGrammar(pack: nil), rewriter: .init(generate: generator)) { _, _ in nil }
    }

    private func awaitRewrite(_ session: QuickFixSession) async throws -> QuickFixRewrite.Result {
        let done = expectation(description: "Rewrite finished")
        session.onChange = { [weak session] in
            if case .rewrite(_, .some) = session?.phase { done.fulfill() }
        }
        defer { session.onChange = nil }
        session.rewrite()
        await fulfillment(of: [done], timeout: 3)
        guard case let .rewrite(_, result) = session.phase else { throw QuickFixEdit.Unavailable.selectText }
        return try XCTUnwrap(result)
    }

    func testRewriteOnlyAfterManualReviewUsesTheSelectedOriginalAndKeepsSurroundings() async throws {
        let text = "Please kindly send me the report today."
        let proposal = "Please send me the report today."
        let requested = expectation(description: "One explicit request")
        requested.assertForOverFulfill = true
        let checker = rewriteChecker { original, language in
            requested.fulfill()
            XCTAssertEqual(original, text)
            XCTAssertEqual(language, "en")
            return .text(proposal)
        }
        let field = Editor("Private prefix. ", selected: "  " + text + " ", after: " Private suffix.")
        let session = QuickFixSession(target: field, checker: checker, incognito: { false })
        session.refresh()
        session.rewrite()
        XCTAssertFalse(session.canRewrite)
        XCTAssertEqual(field.contentReads, 0)
        let grammar = try await review(session)
        XCTAssertNil(grammar.correction)
        XCTAssertTrue(session.canRewrite)
        let preview = try await awaitRewrite(session)
        await fulfillment(of: [requested], timeout: 1)
        XCTAssertEqual(preview, .suggestion(proposal, .model))
        XCTAssertEqual(field.writes, 0)
        XCTAssertFalse(session.canRewrite)
        session.rewrite()
        session.apply()
        XCTAssertEqual(field.before, "Private prefix.   " + proposal + " ")
        XCTAssertEqual(field.after, " Private suffix.")
        XCTAssertEqual(field.writes, 1)
        XCTAssertEqual(session.action, .undo)
        session.tap()
        XCTAssertEqual(field.before, "Private prefix.   " + text + " ")
        XCTAssertEqual(field.after, " Private suffix.")
        XCTAssertNil(session.edit)
        XCTAssertEqual(session.phase, .idle)
    }

    func testBackOrDismissKeepsTheGrammarPreviewAndNeverCommitsIt() async throws {
        let original = "В данный момент времени дети играет в парк"
        let checker = rewriteChecker { text, _ in
            XCTAssertEqual(text, original)
            return .unavailable(.language)
        }
        let field = Editor(original)
        let session = QuickFixSession(target: field, checker: checker, incognito: { false })
        let grammar = try await review(session)
        XCTAssertEqual(grammar.correction, "В данный момент времени дети играет в парке")
        let shorter = try await awaitRewrite(session)
        XCTAssertEqual(shorter, .suggestion("Сейчас дети играет в парк", .rules(.language)))
        session.backToCheck()
        XCTAssertEqual(session.phase, .result(grammar))
        XCTAssertEqual(field.writes, 0)
        _ = try await awaitRewrite(session)
        session.dismiss()
        session.apply()
        XCTAssertNil(session.edit)
        XCTAssertEqual(field.writes, 0)
        _ = try await review(session)
        _ = try await awaitRewrite(session)
        session.backToCheck()
        session.apply()
        XCTAssertEqual(field.before, grammar.correction)
        session.tap()
        XCTAssertEqual(field.before, original)
    }

    func testMixedRewriteCanApplyAtTheCursorAndUndoWithoutAModel() async throws {
        let text = "В данный момент я проверяю GitHub"
        let field = Editor("Привет! " + text + "  ")
        let checker = rewriteChecker { _, _ in
            XCTFail("This draft must stay on the mixed-language path")
            return .unavailable(.failed)
        }
        let session = QuickFixSession(target: field, checker: checker, incognito: { false })
        _ = try await review(session)
        let proposal = try await awaitRewrite(session)
        XCTAssertEqual(proposal, .suggestion("Сейчас я проверяю GitHub", .rules(.mixed)))
        session.apply()
        XCTAssertEqual(field.before, "Привет! Сейчас я проверяю GitHub  ")
        session.tap()
        XCTAssertEqual(field.before, "Привет! " + text + "  ")
    }

    func testNoRewriteForIncognitoProtectedFieldsOrSingleWords() async throws {
        let checker = rewriteChecker { _, _ in
            XCTFail("Unexpected rewrite")
            return .unavailable(.failed)
        }
        let field = Editor("Please kindly send me the agenda.")
        let session = QuickFixSession(target: field, checker: checker, incognito: { true })
        _ = try await review(session)
        XCTAssertFalse(session.canRewrite)
        let reads = field.contentReads
        session.rewrite()
        XCTAssertEqual(field.contentReads, reads)
        XCTAssertEqual(field.writes, 0)

        let fieldSession = QuickFixSession(target: field, checker: checker, incognito: { false })
        let keyboard = FullKeyboardView(model: KeyboardViewModel(), target: field)
        fieldSession.engine = keyboard.engine
        _ = try await review(fieldSession)
        keyboard.engine.incognito = true
        XCTAssertFalse(fieldSession.canRewrite)
        fieldSession.rewrite()
        keyboard.engine.incognito = false
        field.before = "малако"
        _ = try await review(fieldSession)
        XCTAssertFalse(fieldSession.canRewrite)
        fieldSession.dismiss()
        field.before = "Please kindly send me the agenda."
        _ = try await review(fieldSession)
        field.textContentType = .oneTimeCode
        let prior = field.contentReads
        fieldSession.rewrite()
        XCTAssertEqual(fieldSession.phase, .idle)
        XCTAssertEqual(field.contentReads, prior)
        XCTAssertEqual(field.writes, 0)
    }

    func testCancelBackAndMovedCursorIgnoreLateResponses() async throws {
        for action in ["dismiss", "back", "move"] {
            let started = expectation(description: "Started")
            let cancelled = expectation(description: "Cancelled")
            let signal = AsyncStream<Void>.makeStream()
            defer { signal.continuation.finish() }
            let checker = rewriteChecker { _, _ in
                started.fulfill()
                for await _ in signal.stream { break }
                XCTAssertTrue(Task.isCancelled)
                cancelled.fulfill()
                return .text("Please send me the file.")
            }
            let field = Editor("Please kindly send me the file.")
            let session = QuickFixSession(target: field, checker: checker, incognito: { false })
            let grammar = try await review(session)
            session.rewrite()
            await fulfillment(of: [started], timeout: 2)
            XCTAssertEqual(session.phase, .rewrite(grammar, nil))
            session.apply()
            XCTAssertEqual(field.writes, 0)
            if action == "back" {
                session.backToCheck()
            } else if action == "move" {
                field.before = "Please"
                field.after = " kindly send me the file."
                session.refresh()
            } else {
                session.dismiss()
            }
            await fulfillment(of: [cancelled], timeout: 2)
            XCTAssertEqual(session.phase, action == "back" ? .result(grammar) : .idle)
            XCTAssertEqual(field.writes, 0)
        }
    }

    func testNewRequestAfterCancellationAndUndoAfterAFieldChange() async throws {
        let first = "Please kindly send me the report."
        let second = "Please kindly call me today."
        let started = expectation(description: "First request started")
        let cancelled = expectation(description: "Old request cancelled")
        let signal = AsyncStream<Void>.makeStream()
        defer { signal.continuation.finish() }
        let checker = rewriteChecker { text, _ in
            if text == first {
                started.fulfill()
                for await _ in signal.stream { break }
                XCTAssertTrue(Task.isCancelled)
                cancelled.fulfill()
                return .text("Please send me the report.")
            }
            XCTAssertEqual(text, second)
            return .text("Please call me today.")
        }
        let field = Editor(first)
        let session = QuickFixSession(target: field, checker: checker, incognito: { false })
        _ = try await review(session)
        session.rewrite()
        await fulfillment(of: [started], timeout: 2)
        field.before = second
        session.refresh()
        _ = try await review(session)
        let result = try await awaitRewrite(session)
        await fulfillment(of: [cancelled], timeout: 2)
        XCTAssertEqual(result, .suggestion("Please call me today.", .model))
        XCTAssertEqual(field.writes, 0)
        session.apply()
        XCTAssertEqual(field.before, "Please call me today.")
        field.documentIdentifier = UUID()
        let writes = field.writes
        session.tap()
        XCTAssertEqual(field.writes, writes)
        XCTAssertEqual(session.phase, .idle)
    }

    func testUnavailableRewriteNeverAppliesThePriorGrammarChangeByAccident() async throws {
        let field = Editor("She go to work.")
        let checker = rewriteChecker { _, _ in .unavailable(.disabled) }
        let session = QuickFixSession(target: field, checker: checker, incognito: { false })
        let grammar = try await review(session)
        XCTAssertNotNil(grammar.correction)
        let rewrite = try await awaitRewrite(session)
        XCTAssertEqual(rewrite, .unavailable(.disabled))
        XCTAssertNil(session.phase.correction)
        session.apply()
        XCTAssertEqual(field.writes, 0)
        session.backToCheck()
        XCTAssertEqual(session.phase, .result(grammar))
    }

    func testRewriteNeverWritesToChangedTextSelectionCursorOrDocument() async throws {
        let changes: [(Editor) -> Void] = [
            { $0.before += "!" }, { $0.after = "!" }, { $0.selection = "different" },
            { $0.documentIdentifier = UUID() }, { $0.isSecureTextEntry = true },
            { $0.textContentType = .creditCardNumber }, { $0.keyboardType = .emailAddress }
        ]
        for change in changes {
            let field = Editor("Please kindly send me the file.")
            let checker = rewriteChecker { _, _ in .text("Please send me the file.") }
            let session = QuickFixSession(target: field, checker: checker, incognito: { false })
            _ = try await review(session)
            let result = try await awaitRewrite(session)
            XCTAssertNotNil(result.text)
            change(field)
            session.apply()
            XCTAssertEqual(session.phase, .idle)
            XCTAssertEqual(field.writes, 0)
        }
    }
}
