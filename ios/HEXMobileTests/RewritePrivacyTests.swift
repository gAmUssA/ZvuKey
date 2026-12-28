@testable import HEX
import UIKit
import XCTest

extension QuickFixTests {
    func testLateRewriteRechecksTheHostEvenWithoutACallback() async throws {
        for changed in ["field", "text", "secure", "incognito"] {
            let field = Editor("Please kindly send me the report.")
            var incognito = false
            let started = expectation(description: "Generation started")
            let dismissed = expectation(description: "Stale reply discarded")
            let signal = AsyncStream<Void>.makeStream()
            let rewriter = QuickFixRewrite { _, _ in
                started.fulfill()
                for await _ in signal.stream { break }
                return .text("Please send me the report.")
            }
            let checker = QuickFixChecker(rewriter: rewriter) { _, _ in nil }
            let session = QuickFixSession(target: field, checker: checker, incognito: { incognito })
            _ = try await review(session)
            session.onChange = { [weak session] in
                if session?.phase == .idle { dismissed.fulfill() }
            }
            session.rewrite()
            await fulfillment(of: [started], timeout: 2)
            let reads = field.contentReads
            switch changed {
            case "field": field.documentIdentifier = UUID()
            case "text": field.before += "!"
            case "secure": field.isSecureTextEntry = true
            default: incognito = true
            }
            signal.continuation.finish()
            await fulfillment(of: [dismissed], timeout: 2)
            XCTAssertNil(session.edit)
            XCTAssertEqual(field.writes, 0)
            if changed != "text" { XCTAssertEqual(field.contentReads, reads) }
        }
    }

    func testPrivacyChangesWithdrawAPendingRewriteBeforeApply() async throws {
        for refresh in [false, true] {
            let field = Editor("Please kindly send me the report.")
            var incognito = false
            let rewriter = QuickFixRewrite { _, _ in .text("Please send me the report.") }
            let checker = QuickFixChecker(rewriter: rewriter) { _, _ in nil }
            let session = QuickFixSession(target: field, checker: checker, incognito: { incognito })
            _ = try await review(session)
            let ready = expectation(description: "Suggestion available")
            session.onChange = { [weak session] in
                if session?.phase.correction != nil { ready.fulfill() }
            }
            session.rewrite()
            await fulfillment(of: [ready], timeout: 2)
            let reads = field.contentReads
            incognito = true
            if refresh { session.refresh() }
            session.apply()
            XCTAssertEqual(field.writes, 0)
            XCTAssertEqual(field.contentReads, reads)
            XCTAssertNil(session.edit)
            XCTAssertEqual(session.phase, .idle)
        }
    }

    func testTypingManualChecksAndReviewingDictationCannotRequestARewrite() async throws {
        let field = Editor("Please kindly send me the report.")
        let rewriter = QuickFixRewrite { _, _ in
            XCTFail("Rewrite needs a separate manual action")
            return .unavailable(.failed)
        }
        let checker = QuickFixChecker(russian: RussianGrammar(pack: nil), rewriter: rewriter) { _, _ in nil }
        let session = QuickFixSession(
            target: field, checker: checker, incognito: { false }, reviewMode: { .punctuation }
        )
        session.refresh()
        _ = try await review(session)
        XCTAssertTrue(session.canRewrite)
        XCTAssertTrue(session.canFixLayout)
        session.dismiss()
        let offered = expectation(description: "Punctuation offer")
        session.onChange = { [weak session] in
            if case .suggested = session?.phase { offered.fulfill() }
        }
        let insertion = " я думаю что успею. "
        session.willInsertDictation(
            insertion, context: .init(before: field.before, after: "", hasText: true),
            options: .init(capitalize: true, endsWithPeriod: true, developerTerms: false, mayReplacePeriod: true)
        )
        field.insertText(insertion)
        await fulfillment(of: [offered], timeout: 2)
        session.tap()
        XCTAssertFalse(session.canRewrite)
        let dictation = session.phase
        XCTAssertFalse(session.canFixLayout)
        session.fixLayout()
        session.rewrite()
        XCTAssertEqual(session.phase, dictation)
        XCTAssertEqual(field.writes, 1)
    }
}
