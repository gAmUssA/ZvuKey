@testable import HEX
import XCTest

extension QuickFixTests {
    private func layoutSession(_ field: Editor, incognito: @escaping () -> Bool = { false }) -> QuickFixSession {
        QuickFixSession(
            target: field, checker: QuickFixChecker(russian: RussianGrammar(pack: nil)) { _, _ in nil },
            incognito: incognito
        )
    }

    func testLayoutRepairWhileCheckingAndUndoInHostField() {
        let field = Editor("Already here. Ghbdtn!  ")
        let session = layoutSession(field)
        session.refresh()
        session.fixLayout()
        XCTAssertFalse(session.canFixLayout)
        XCTAssertEqual(field.contentReads, 0)
        session.tap()
        XCTAssertTrue(session.canFixLayout)
        session.fixLayout()
        XCTAssertTrue(session.phase.showsPanel)
        XCTAssertEqual(session.phase.correction, "Привет!")
        XCTAssertFalse(session.canRewrite)
        XCTAssertEqual(field.writes, 0)
        session.apply()
        XCTAssertEqual(field.before, "Already here. Привет!  ")
        XCTAssertEqual(session.action, .undo)
        session.tap()
        XCTAssertEqual(field.before, "Already here. Ghbdtn!  ")
        XCTAssertEqual(session.phase, .idle)
        XCTAssertTrue(session.layoutChoices.isEmpty)
    }

    func testLayoutSelectionAndPreviewDoNotReplaceUntilApply() async throws {
        let field = Editor("Before ", selected: " Priwet ", after: "after")
        let session = layoutSession(field)
        let prior = try await review(session)
        session.fixLayout()
        session.selectLayout(.verty)
        XCTAssertEqual(session.phase.correction, "Привет")
        session.backToCheck()
        XCTAssertEqual(session.phase, .result(prior))
        XCTAssertEqual(field.writes, 0)
        session.fixLayout()
        session.selectLayout(.sherty)
        XCTAssertEqual(session.phase.correction, "Пришет")
        session.selectLayout(.verty)
        session.apply()
        XCTAssertEqual(field.before, "Before  Привет ")
        XCTAssertEqual(field.writes, 1)
        XCTAssertEqual(field.after, "after")
        session.tap()
        XCTAssertEqual(field.before, "Before  Priwet ")
    }

    func testLayoutCanReturnToAnInterruptedCheck() async {
        let field = Editor("Дети играет в парк")
        let session = layoutSession(field)
        session.tap()
        session.fixLayout()
        XCTAssertTrue(session.phase.isLayout)
        let ready = expectation(description: "Manual check resumed")
        session.onChange = { [weak session] in
            if case .result = session?.phase { ready.fulfill() }
        }
        session.backToCheck()
        await fulfillment(of: [ready], timeout: 3)
        XCTAssertEqual(session.phase.correction, "Дети играют в парке")
        XCTAssertEqual(field.writes, 0)
    }

    func testPhoneticMapIsFirstWhenActiveAndReverseRepairPreservesCase() {
        let field = Editor("ПРИВЕТ")
        let session = layoutSession(field)
        let keyboard = FullKeyboardView(model: KeyboardViewModel(), target: field)
        session.engine = keyboard.engine
        keyboard.engine.language = .russianPhonetic
        keyboard.engine.letterLayout = .yaverty
        session.tap()
        session.fixLayout()
        XCTAssertEqual(session.phase.correction, "PRIWET")
        session.apply()
        XCTAssertEqual(field.before, "PRIWET")
        XCTAssertEqual(keyboard.engine.language, .russianPhonetic)
        XCTAssertEqual(keyboard.engine.letterLayout, .yaverty)
        field.before += "x"
        session.tap()
        XCTAssertEqual(field.before, "PRIWETx")
    }

    func testWrongLayoutRequiresOneScriptAndAnEligibleUnchangedField() {
        for text in ["hi привет", "user@domain.com", "ё", "42"] {
            let field = Editor(text)
            let session = layoutSession(field)
            session.tap()
            XCTAssertFalse(session.canFixLayout, text)
            session.fixLayout()
            XCTAssertFalse(session.phase.isLayout)
            session.dismiss()
            XCTAssertEqual(field.writes, 0)
        }
        for change in 0 ... 4 {
            var incognito = false
            let field = Editor("руддщ")
            let session = layoutSession(field) { incognito }
            session.tap()
            session.fixLayout()
            XCTAssertEqual(session.phase.correction, "hello")
            let reads = field.contentReads
            switch change {
            case 0: field.documentIdentifier = UUID()
            case 1: field.isSecureTextEntry = true
            case 2: incognito = true
            case 3: field.textContentType = .oneTimeCode
            default: field.before += "!"
            }
            session.apply()
            if change != 4 { XCTAssertEqual(field.contentReads, reads) }
            XCTAssertEqual(session.phase, .idle)
            XCTAssertEqual(field.writes, 0)
        }
    }
}
