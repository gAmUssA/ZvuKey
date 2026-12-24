import SwiftUI
import UIKit
import XCTest
@testable import HEX

/// Exercise the actual strip and text engine with an in-memory host. No microphone or host app.
@MainActor
final class RussianReviewKeyboardTests: XCTestCase {
    private let insertion = "привет как дела. "
    private let options = RussianReviewOptions(
        capitalize: true, endsWithPeriod: true, developerTerms: false, mayReplacePeriod: true
    )
    private let checker = QuickFixChecker(russian: RussianGrammar(pack: nil)) { _, _ in nil }

    func testQuickFixInAMessageBeforeSendWithoutDownloads() async throws {
        try await checkMessage("Дети играет в парк", expected: "Дети играют в парке", placement: .stripTrailing)
        try await checkMessage("после работа", expected: "после работы", placement: .stripLeading)
        try await checkMessage(
            "Когда закончишь напиши в Slack", expected: "Когда закончишь, напиши в Slack", placement: .stripTrailing
        )
    }

    private func checkMessage(_ text: String, expected: String, placement: HexKeyPlacement) async throws {
        let draft = "До встречи! " + text + "  "
        let field = FixtureTextTarget(text: draft)
        field.returnKeyType = .send
        field.hidesAfterText = true
        let (keyboard, session) = prepareKeyboard(for: field, placement: placement)
        let ready = expectation(description: "Message checked")
        session.onChange = { [weak session, weak keyboard] in
            keyboard?.refreshStrip()
            if case .result = session?.phase { ready.fulfill() }
        }
        session.refresh()
        keyboard.refreshStrip()
        keyboard.layoutIfNeeded()
        let check = try button("quickFix.check", in: keyboard.stripView)
        check.sendActions(for: .touchUpInside)
        await fulfillment(of: [ready], timeout: 3)
        guard case .result(let result) = session.phase else { return XCTFail("No preview") }
        XCTAssertEqual(session.edit?.text, text)
        XCTAssertEqual(field.text, draft)
        XCTAssertEqual(result.correction, expected)
        session.apply()
        XCTAssertEqual(field.text, "До встречи! " + expected + "  ")
        keyboard.layoutIfNeeded()
        try button("quickFix.undo", in: keyboard.stripView).sendActions(for: .touchUpInside)
        XCTAssertEqual(field.text, draft)
    }

    func testReviewMarksOnlyTheCommaAndTheChangedName() {
        let heard = "Я думаю что пора обновить докер."
        let replacement = "Я думаю, что пора обновить Docker."
        let from = QuickFixPanel.highlight(heard, comparedTo: replacement, removed: true)
        let proposal = QuickFixPanel.highlight(replacement, comparedTo: heard)
        XCTAssertEqual(String(from.characters), heard)
        XCTAssertEqual(String(proposal.characters), replacement)
        let deleted = from.runs.filter { $0.strikethroughStyle != nil }.map { String(from.characters[$0.range]) }
        let added = proposal.runs.filter { $0.inlinePresentationIntent == .stronglyEmphasized }
            .map { String(proposal.characters[$0.range]) }
        XCTAssertEqual(deleted, ["докер"])
        XCTAssertEqual(added, [",", "Docker"])
    }

    func testPunctuationReviewPreservesSpacingAndWholeWordEdits() {
        let original = "  Привет !\nКак  дела. "
        let correction = "  Привет!\nКак  дела? "
        let updated = QuickFixPanel.highlight(correction, comparedTo: original)
        XCTAssertEqual(String(updated.characters), correction)
        let onlyComma = QuickFixPanel.highlight("Да, спасибо", comparedTo: "Да спасибо")
        let added = onlyComma.runs.filter { $0.backgroundColor != nil }.map { String(onlyComma.characters[$0.range]) }
        XCTAssertEqual(added, [","])
        XCTAssertFalse(onlyComma.runs.contains { $0.underlineStyle != nil })
        let spaced = QuickFixPanel.highlight("Привет!", comparedTo: "Привет !")
        XCTAssertTrue(spaced.runs.contains { $0.underlineStyle != nil })
    }

    func testUndoTitleFitsAndKeepsItsFullVoiceOverLabelWhenTheStripResizes() throws {
        let strip = KeyboardStripView(frame: CGRect(x: 0, y: 0, width: 220, height: 44))
        strip.update(suggestions: [], showsUndo: true, statusText: nil, quickFix: .review)
        strip.layoutIfNeeded()
        let undo = try button("dictation.undo", in: strip)
        XCTAssertEqual(undo.configuration?.title, String(localized: "Undo"))
        XCTAssertEqual(undo.accessibilityLabel, String(localized: "Undo dictation"))
        strip.frame.size.width = 465
        strip.layoutIfNeeded()
        XCTAssertEqual(undo.configuration?.title, String(localized: "Undo dictation"))
        XCTAssertTrue(strip.hitTest(undo.center, with: nil) === undo)
    }

    func testReviewAndDictationUndoAreSeparateActionsUnderEitherThumb() async throws {
        for placement in [HexKeyPlacement.stripLeading, .stripTrailing] {
            let field = FixtureTextTarget()
            let (keyboard, session) = try await dictate(into: field, placement: placement)
            let strip = keyboard.stripView
            let review = try button("quickFix.review", in: strip)
            let undo = try button("dictation.undo", in: strip)
            XCTAssertNotNil(review.configuration?.attributedTitle)
            XCTAssertEqual(undo.accessibilityLabel, String(localized: "Undo dictation"))
            XCTAssertFalse(undo.frame.intersects(review.frame))
            XCTAssertFalse(keyboard.hexKey.frame.intersects(strip.frame))
            XCTAssertEqual(field.text, insertion)

            if placement == .stripLeading {
                undo.sendActions(for: .touchUpInside)
                XCTAssertEqual(field.text, "")
                XCTAssertEqual(session.phase, .idle)
                XCTAssertTrue(review.isHidden)
                continue
            }
            review.sendActions(for: .touchUpInside)
            XCTAssertTrue(session.phase.showsPanel)
            XCTAssertEqual(field.text, insertion)
            session.apply()
            keyboard.layoutIfNeeded()
            XCTAssertEqual(field.text, "Привет, как дела? ")
            XCTAssertTrue(undo.isHidden)
            let revert = try button("quickFix.undo", in: strip)
            revert.sendActions(for: .touchUpInside)
            XCTAssertEqual(field.text, insertion)
            XCTAssertEqual(session.phase, .idle)
        }
    }

    private func prepareKeyboard(
        for field: FixtureTextTarget, placement: HexKeyPlacement, english: Bool = false
    ) -> (FullKeyboardView, QuickFixSession) {
        field.documentIdentifier = UUID()
        let model = KeyboardViewModel()
        let keyboard = FullKeyboardView(model: model, target: field)
        keyboard.frame = CGRect(x: 0, y: 0, width: 320, height: 262)
        keyboard.hexPlacementOverride = placement
        keyboard.prepareForField()
        let session = QuickFixSession(target: field, checker: checker, reviewMode: { .init(englishSpelling: english) })
        session.engine = keyboard.engine
        keyboard.quickFix = session
        session.onEdit = { [weak keyboard] in keyboard?.didQuickFix() }
        return (keyboard, session)
    }

    private func dictate(
        into field: FixtureTextTarget, placement: HexKeyPlacement,
        text: String? = nil, permissions: RussianReviewOptions? = nil
    ) async throws -> (FullKeyboardView, QuickFixSession) {
        let insertion = text ?? self.insertion
        let options = permissions ?? self.options
        let (keyboard, session) = prepareKeyboard(
            for: field, placement: placement, english: options.englishSpelling != nil
        )
        let ready = expectation(description: "Review available")
        session.onChange = { [weak session, weak keyboard] in
            keyboard?.refreshStrip()
            if case .suggested = session?.phase { ready.fulfill() }
        }
        let result = KeyboardResult(id: "r", transcript: insertion, russianReview: options)
        let finished = KeyboardLocalCapturePhase.finished(jobID: "job", result: result)
        let snapshot = try XCTUnwrap(finished.snapshot(now: 100, loudnessDB: -60))
        let context = DictationEditTracker.Context(before: nil, after: nil, hasText: false)
        session.willInsertDictation(insertion, context: context, options: snapshot.russianReview)
        field.insertText(insertion)
        keyboard.didInsertDictation(insertion)
        keyboard.model.applyBridgeState(
            hasFullAccess: true, snapshot: snapshot, isModelInstalled: true,
            style: .polished, now: 100, clearPending: true, animated: false
        )
        session.refresh()
        keyboard.textDidChange()
        await fulfillment(of: [ready], timeout: 3)
        XCTAssertEqual(keyboard.model.stagePhase, .idle)
        keyboard.layoutIfNeeded()
        return (keyboard, session)
    }

    private func button(_ identifier: String, in strip: KeyboardStripView) throws -> UIButton {
        let button = try XCTUnwrap(strip.subviews.first { $0.accessibilityIdentifier == identifier } as? UIButton)
        XCTAssertFalse(button.isHidden)
        XCTAssertTrue(strip.hitTest(button.center, with: nil) === button)
        return button
    }

    func testWaitsForTheHostToEchoTheInsertionBeforeOfferingIt() async {
        let field = EchoTarget(text: "Было. ")
        field.documentIdentifier = UUID()
        let session = QuickFixSession(target: field, checker: checker, reviewMode: { .punctuation })
        let read = expectation(description: "First context is behind the insertion")
        field.onFirstRead = { read.fulfill() }
        let context = DictationEditTracker.Context(before: field.text, after: "", hasText: true)
        session.willInsertDictation(insertion, context: context, options: options)
        await fulfillment(of: [read], timeout: 3)
        XCTAssertEqual(session.phase, .idle)
        field.insertText(insertion)
        session.refresh()
        XCTAssertEqual(session.action, .review)
        XCTAssertEqual(field.text, "Было. " + insertion)
    }
}

@MainActor
private final class EchoTarget: FixtureTextTarget {
    var onFirstRead: (() -> Void)?

    override var documentContextBeforeInput: String? {
        onFirstRead?()
        onFirstRead = nil
        return super.documentContextBeforeInput
    }
}

extension RussianReviewKeyboardTests {
    private var spellings: RussianReviewOptions {
        .init(capitalize: true, endsWithPeriod: true, developerTerms: false, mayReplacePeriod: true,
              englishSpelling: .standard)
    }

    func testEnglishReviewRequiresCapturedAndCurrentPermissionBeforeReadingTheHost() {
        let context = DictationEditTracker.Context(before: nil, after: nil, hasText: false)
        let field = EchoTarget()
        field.documentIdentifier = UUID(uuidString: "00000000-0000-0000-0000-000000000001")
        field.onFirstRead = { XCTFail("Read protected context") }
        field.onTextDidChange = { XCTFail("Changed the field") }
        let revoked = QuickFixSession(target: field, checker: checker, reviewMode: { .punctuation })
        revoked.willInsertDictation("Ай нид зис бай фрайдей.", context: context, options: spellings)
        XCTAssertNil(revoked.edit)
        let enabled = QuickFixSession(target: field, checker: checker, reviewMode: { .init(englishSpelling: true) })
        for protected in [true, false] {
            field.isSecureTextEntry = protected
            if !protected { field.textContentType = .oneTimeCode }
            enabled.willInsertDictation("Ай нид зис бай фрайдей.", context: context, options: spellings)
            XCTAssertNil(enabled.edit)
        }
        XCTAssertTrue(field.text.isEmpty)
    }

    func testEnglishReviewCannotApplyAfterTheUserOptsOut() async {
        let field = EchoTarget()
        field.documentIdentifier = UUID(uuidString: "00000000-0000-0000-0000-000000000001")
        var writes = 0
        field.onTextDidChange = { writes += 1 }
        var allowed = true
        let session = QuickFixSession(
            target: field, checker: checker, reviewMode: { .init(englishSpelling: allowed) }
        )
        let ready = expectation(description: "Spelling suggestion ready")
        session.onChange = { [weak session] in
            if case .suggested = session?.phase { ready.fulfill() }
        }
        let insertion = "Кэн ю хелп ми? "
        let context = DictationEditTracker.Context(before: nil, after: nil, hasText: false)
        session.willInsertDictation(insertion, context: context, options: spellings)
        field.insertText(insertion)
        await fulfillment(of: [ready], timeout: 3)
        session.tap()
        XCTAssertTrue(session.phase.showsPanel)
        allowed = false
        session.apply()
        XCTAssertEqual(session.phase, .idle)
        XCTAssertEqual(field.text, insertion)
        XCTAssertEqual(writes, 1)
    }

    func testEnglishReviewWaitsForApplyAndCanBeDismissedOrUndone() async throws {
        let input = "I need this by фрайдэй. "
        for placement in [HexKeyPlacement.stripLeading, .stripTrailing] {
            let field = FixtureTextTarget()
            let (keyboard, session) = try await dictate(
                into: field, placement: placement, text: input, permissions: spellings
            )
            XCTAssertEqual(field.text, input)
            try button("quickFix.review", in: keyboard.stripView).sendActions(for: .touchUpInside)
            guard case .result(let result) = session.phase else { return XCTFail("Missing English preview") }
            XCTAssertEqual(result.source, .englishDictation)
            XCTAssertEqual(result.correction, "I need this by Friday.")
            XCTAssertEqual(field.text, input)
            if placement == .stripLeading {
                session.dismiss()
                session.apply()
            } else {
                session.apply()
                XCTAssertEqual(field.text, "I need this by Friday. ")
                keyboard.layoutIfNeeded()
                try button("quickFix.undo", in: keyboard.stripView).sendActions(for: .touchUpInside)
            }
            XCTAssertEqual(field.text, input)
            XCTAssertEqual(session.phase, .idle)
        }
    }

    func testEnglishReviewNeverReplacesTextAfterTheCursorMoves() async throws {
        let field = FixtureTextTarget()
        let input = "Ай нид зис бай фрайдей. "
        let (keyboard, session) = try await dictate(
            into: field, placement: .stripTrailing, text: input, permissions: spellings
        )
        try button("quickFix.review", in: keyboard.stripView).sendActions(for: .touchUpInside)
        XCTAssertTrue(session.phase.showsPanel)
        field.adjustTextPosition(byCharacterOffset: -1)
        session.apply()
        XCTAssertEqual(field.text, input)
        XCTAssertEqual(field.cursorIndex, input.count - 1)
        XCTAssertEqual(session.phase, .idle)
    }
}
