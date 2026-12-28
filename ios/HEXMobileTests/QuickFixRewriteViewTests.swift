@testable import HEX
import SwiftUI
import XCTest

@MainActor
final class QuickFixRewriteViewTests: XCTestCase {
    private struct Panel {
        let width: CGFloat
        let height: CGFloat
        let language: String
        let size: DynamicTypeSize
        let theme: ColorScheme
    }

    private func present(_ session: QuickFixSession, rewrite: Bool = false) async {
        let ready = expectation(description: "Keyboard panel updated")
        session.onChange = { [weak session] in
            guard let session else { return }
            switch session.phase {
            case .result where !rewrite, .rewrite(_, .some) where rewrite: ready.fulfill()
            default: break
            }
        }
        if rewrite { session.rewrite() } else { session.tap() }
        await fulfillment(of: [ready], timeout: 3)
        session.onChange = nil
        XCTAssertTrue(session.phase.showsPanel)
        XCTAssertEqual(session.phase.isRewrite, rewrite)
    }

    func testFullAndCompactPanelsShowDifferentStatesWithoutEditingTheHost() async throws {
        let field = QuickFixTests.Editor("В данный момент я проверяю GitHub.")
        let checker = QuickFixChecker(russian: RussianGrammar(pack: nil)) { _, _ in nil }
        let session = QuickFixSession(target: field, checker: checker, incognito: { false })
        await present(session)
        XCTAssertTrue(session.canRewrite)
        let original = try await render(session, stage: "check")
        await present(session, rewrite: true)
        XCTAssertEqual(session.phase.correction, "Сейчас я проверяю GitHub.")
        let preview = try await render(session, stage: "preview")
        for (before, after) in zip(original, preview) { XCTAssertNotEqual(before, after) }
        session.backToCheck()
        XCTAssertTrue(session.canRewrite)
        session.dismiss()
        XCTAssertEqual(field.writes, 0)
    }

    func testModelAndUnavailablePreviewsHaveDifferentActions() async throws {
        let field = QuickFixTests.Editor("Please kindly send me the report today.")
        for eligible in [true, false] {
            let editor = QuickFixRewrite { _, _ in
                eligible ? .text("Please send me the report today.") : .unavailable(.disabled)
            }
            let checker = QuickFixChecker(rewriter: editor) { _, _ in nil }
            let session = QuickFixSession(target: field, checker: checker, incognito: { false })
            await present(session)
            await present(session, rewrite: true)
            XCTAssertEqual(session.phase.correction != nil, eligible)
            _ = try await render(session, stage: eligible ? "model" : "disabled")
            session.dismiss()
        }
        XCTAssertEqual(field.writes, 0)
    }

    func testGrammarCorrectionAndRewriteAreSeparateActions() async throws {
        let field = QuickFixTests.Editor("Когда закончишь напиши в Slack")
        let session = QuickFixSession(target: field, incognito: { false })
        await present(session)
        XCTAssertEqual(session.phase.correction, "Когда закончишь, напиши в Slack")
        XCTAssertTrue(session.canRewrite)
        _ = try await render(session, stage: "choices")
        session.dismiss()
        XCTAssertEqual(field.writes, 0)
    }

    func testLayoutChoicesFitBesideGrammarAndRewrite() async throws {
        let field = QuickFixTests.Editor("Дети играет в парк")
        let checker = QuickFixChecker(russian: RussianGrammar(pack: nil)) { _, _ in nil }
        let session = QuickFixSession(target: field, checker: checker, incognito: { false })
        await present(session)
        XCTAssertTrue(session.canRewrite)
        XCTAssertTrue(session.canFixLayout)
        XCTAssertEqual(session.phase.correction, "Дети играют в парке")
        let before = try await render(session, stage: "tools")
        session.fixLayout()
        XCTAssertTrue(session.phase.isLayout)
        XCTAssertFalse(session.canRewrite)
        let choices = try await render(session, stage: "layout")
        for (check, preview) in zip(before, choices) { XCTAssertNotEqual(check, preview) }
        session.backToCheck()
        XCTAssertEqual(session.phase.correction, "Дети играют в парке")
        session.dismiss()
        XCTAssertEqual(field.writes, 0)
        field.before = "Ghbdtn"
        await present(session)
        XCTAssertTrue(session.canFixLayout)
        _ = try await render(session, stage: "word")
        session.fixLayout()
        XCTAssertEqual(session.phase.correction, "Привет")
        _ = try await render(session, stage: "repair")
        session.apply()
        XCTAssertEqual(field.before, "Привет")
        session.tap()
        XCTAssertEqual(field.before, "Ghbdtn")
    }

    private func render(_ session: QuickFixSession, stage: String) async throws -> [Data] {
        let scene = try XCTUnwrap(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let window = UIWindow(windowScene: scene)
        let parent = QuickFixPanelContainer()
        window.rootViewController = parent
        window.isHidden = false
        defer { window.isHidden = true }
        await fulfillment(of: [parent.visible], timeout: 3)
        let formats: [Panel] = [
            .init(width: 320, height: 108, language: "ru", size: .large, theme: .dark),
            .init(width: 320, height: 248, language: "ru", size: .xxLarge, theme: .light),
            .init(width: 393, height: 280, language: "en", size: .large, theme: .dark),
            .init(width: 375, height: 118, language: "zh-Hans", size: .large, theme: .light)
        ]
        return try formats.map { layout in
            let content = QuickFixPanel(session: session, compact: layout.height < 200)
                .environment(\.locale, Locale(identifier: layout.language))
                .environment(\.colorScheme, layout.theme)
                .dynamicTypeSize(layout.size)
            let host = UIHostingController(rootView: content)
            host.safeAreaRegions = []
            host.overrideUserInterfaceStyle = layout.theme == .light ? .light : .dark
            parent.addChild(host)
            let view = try XCTUnwrap(host.view)
            view.frame = CGRect(x: 0, y: 100, width: layout.width, height: layout.height)
            parent.view.addSubview(view)
            host.didMove(toParent: parent)
            view.layoutIfNeeded()
            defer {
                host.willMove(toParent: nil)
                view.removeFromSuperview()
                host.removeFromParent()
            }
            let format = UIGraphicsImageRendererFormat()
            format.scale = 2
            let png = UIGraphicsImageRenderer(size: view.bounds.size, format: format).pngData { _ in
                XCTAssertTrue(view.drawHierarchy(in: view.bounds, afterScreenUpdates: true))
            }
            if let path = ProcessInfo.processInfo.environment["HEX_RENDER_DIR"] {
                let name = "rewrite-\(stage)-\(layout.language)-\(Int(layout.height)).png"
                try png.write(to: URL(fileURLWithPath: path).appending(path: name))
            }
            return png
        }
    }
}

@MainActor
final class QuickFixPanelContainer: UIViewController {
    let visible = XCTestExpectation(description: "The keyboard container appeared")

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        visible.fulfill()
    }
}
