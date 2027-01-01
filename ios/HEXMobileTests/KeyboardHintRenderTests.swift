import UIKit
import XCTest
@testable import HEX

/// Set TEST_RUNNER_HEX_RENDER_DIR to inspect the same key planes used for the pixel comparisons.
@MainActor
final class KeyboardHintRenderTests: XCTestCase {
    private func render(_ plane: KeyboardKeyPlaneView) -> Data {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 3
        return UIGraphicsImageRenderer(size: plane.bounds.size, format: format).pngData { context in
            UIColor(white: 0.11, alpha: 1).setFill()
            context.fill(plane.bounds)
            plane.draw(plane.bounds)
        }
    }

    func testEnglishVisibilityOnlyChangesPaintInPortraitAndSplitLandscape() throws {
        for language: KeyboardLanguage in [.english, .russian, .russianPhonetic, .russianTranslit] {
            for landscape in [false, true] {
                let target = FixtureTextTarget()
                let engine = FullKeyboardEngine(target: target, autocorrect: AutocorrectEngine())
                engine.width = landscape ? 874 : 393
                engine.orientation = landscape ? .landscape : .portrait
                engine.splitInLandscape = true
                engine.language = language
                engine.configureForField()
                let keys = engine.layout.keys
                let plane = KeyboardKeyPlaneView(engine: engine)
                plane.frame = CGRect(x: 0, y: 0, width: engine.width, height: engine.layout.totalHeight)
                let original = render(plane)
                plane.showEnglishCornerHints = false
                XCTAssertEqual(render(plane) != original, language == .english)
                XCTAssertEqual(engine.layout.keys, keys)
                if language == .english {
                    let key = try XCTUnwrap(engine.layout.key(.character("e")))
                    XCTAssertEqual(key.hint, "3")
                }
                plane.showEnglishCornerHints = true
                XCTAssertEqual(render(plane), original)
            }
        }
    }

    func testMovingHintsChangesOnlyLayoutsThatDrawThemAndKeepsTapTargets() {
        for language: KeyboardLanguage in [.english, .russian, .russianPhonetic, .russianTranslit, .german] {
            let engine = FullKeyboardEngine(target: FixtureTextTarget(), autocorrect: AutocorrectEngine())
            engine.width = 393
            engine.language = language
            engine.configureForField()
            let keys = engine.layout.keys
            let plane = KeyboardKeyPlaneView(engine: engine)
            plane.frame = CGRect(x: 0, y: 0, width: 393, height: engine.layout.totalHeight)
            let original = render(plane)
            plane.keyHintsOnLeft = true
            XCTAssertEqual(render(plane) != original, language != .german)
            XCTAssertEqual(engine.layout.keys, keys)
            plane.keyHintsOnLeft = false
            XCTAssertEqual(render(plane), original)
        }
    }

    func testRenderRussianKeycaps() throws {
        guard let dir = ProcessInfo.processInfo.environment["HEX_RENDER_DIR"] else {
            throw XCTSkip("set HEX_RENDER_DIR to render")
        }
        for width: CGFloat in [320, 402, 667, 874] {
            let keyboards: [(KeyboardLanguage, KeyboardLetterLayout)] = [
                (.russianPhonetic, .own), (.russianPhonetic, .yaverty), (.russianTranslit, .own)
            ]
            for (language, layout) in keyboards {
                let target = FixtureTextTarget()
                let engine = FullKeyboardEngine(target: target, autocorrect: AutocorrectEngine())
                engine.width = width
                engine.orientation = width > 500 ? .landscape : .portrait
                engine.splitInLandscape = true
                engine.language = language
                engine.letterLayout = layout
                engine.configureForField()
                let plane = KeyboardKeyPlaneView(engine: engine)
                plane.spaceLabel = language.shortName
                plane.palette = FullKeyboardPalette(isDark: true)
                let size = CGSize(width: width, height: engine.layout.totalHeight)
                plane.frame = CGRect(origin: .zero, size: size)
                if language == .russianTranslit {
                    let key = try XCTUnwrap(engine.layout.key(.character("s")))
                    let point = CGPoint(x: key.frame.midX, y: key.frame.midY)
                    engine.touchBegan(id: 1, at: point)
                    engine.touchEnded(id: 1, at: point)
                    XCTAssertEqual(engine.translitHints["h"], "Ш")
                }
                let variant = layout == .yaverty ? "-yaverty" : ""
                let name = "\(language.rawValue)\(variant)-\(Int(width))"
                let destination = URL(fileURLWithPath: dir)
                try render(plane).write(to: destination.appendingPathComponent("\(name).png"))
                if language == .russianTranslit {
                    plane.keyHintsOnLeft = true
                    try render(plane).write(to: destination.appendingPathComponent("\(name)-left.png"))
                }
            }
        }
    }

    func testRenderHintsOnEveryPosture() throws {
        guard let dir = ProcessInfo.processInfo.environment["HEX_RENDER_DIR"] else {
            throw XCTSkip("set HEX_RENDER_DIR to render")
        }
        let cases: [(String, CGFloat, KeyboardPosture, CGFloat)] = [
            ("iphone-402", 402, .phone, 0),
            ("iphone-440", 440, .phone, 0),
            ("duo-cover-466", 466, .cover, 0),
            ("duo-unfolded-tall-669", 669, .unfoldedTall, 0),
            ("duo-unfolded-wide-951", 951, .unfoldedWide, 0),
        ]
        for (name, width, posture, inset) in cases {
            let target = FixtureTextTarget()
            let engine = FullKeyboardEngine(target: target, autocorrect: AutocorrectEngine())
            engine.width = width
            engine.posture = posture
            engine.windowInset = inset
            engine.configureForField()
            engine.rebuildLayout()
            let letters = engine.layout.keys.filter { (0...2).contains($0.row) && $0.character?.first?.isLetter == true }
            XCTAssertFalse(letters.isEmpty, name)
            XCTAssertTrue(letters.allSatisfy { $0.hint != nil }, "\(name): every letter key has its hint")
            let plane = KeyboardKeyPlaneView(engine: engine)
            plane.palette = FullKeyboardPalette(isDark: true)
            plane.overrideUserInterfaceStyle = .dark
            // As `FullKeyboardView.refreshSpaceLabel` sets it with one language and no Full Access.
            plane.spaceLabel = KeyboardLanguage.english.shortName
            let size = CGSize(width: width, height: engine.layout.totalHeight)
            plane.frame = CGRect(origin: .zero, size: size)
            let destination = URL(fileURLWithPath: dir)
            try render(plane).write(to: destination.appendingPathComponent("\(name).png"))
            plane.keyHintsOnLeft = true
            try render(plane).write(to: destination.appendingPathComponent("\(name)-left.png"))
        }
    }
}
