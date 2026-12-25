@testable import HEX
import UIKit
import XCTest

/// Set TEST_RUNNER_HEX_RENDER_DIR to inspect the number pads on the postures simctl can't show.
@MainActor
final class KeypadRenderTests: XCTestCase {
    private func render(_ plane: KeyboardKeyPlaneView, dark: Bool) -> Data {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 2
        return UIGraphicsImageRenderer(size: plane.bounds.size, format: format).pngData { context in
            UIColor(white: dark ? 0.11 : 0.88, alpha: 1).setFill()
            context.fill(plane.bounds)
            plane.draw(plane.bounds)
        }
    }

    private func makePlane(
        _ type: UIKeyboardType, width: CGFloat, posture: KeyboardPosture, language: KeyboardLanguage = .english
    ) -> KeyboardKeyPlaneView {
        let target = FixtureTextTarget()
        target.keyboardType = type
        let engine = FullKeyboardEngine(target: target, autocorrect: AutocorrectEngine())
        engine.width = width
        engine.posture = posture
        engine.orientation = posture == .phone && width > 500 ? .landscape : .portrait
        engine.keypadOnBothSides = true
        engine.showsGlobe = posture != .phone
        engine.language = language
        engine.configureForField()
        if type == .default {
            for kind in [KeyKind.layerSwitch(.numbers), .layerSwitch(.keypad)] {
                let frame = engine.layout.key(kind)!.frame
                engine.touchBegan(id: 1, at: CGPoint(x: frame.midX, y: frame.midY))
                engine.touchEnded(id: 1, at: CGPoint(x: frame.midX, y: frame.midY))
            }
        }
        let plane = KeyboardKeyPlaneView(engine: engine)
        plane.spaceLabel = language.shortName
        plane.frame = CGRect(x: 0, y: 0, width: width, height: engine.layout.totalHeight)
        return plane
    }

    /// Every key is on both pads, so greying by kind would light the wrong one too.
    func testOnlyThePressedCopyOfAKeyGreys() throws {
        try checkPressedCopies(of: .character("5"), type: .numberPad)
        for kind in [KeyKind.character("5"), .character("-"), .delete, .space, .returnKey] {
            try checkPressedCopies(of: kind, type: .default)
        }
    }

    private func checkPressedCopies(of kind: KeyKind, type: UIKeyboardType) throws {
        let plane = makePlane(type, width: 951, posture: .unfoldedWide)
        let idle = render(plane, dark: true)
        let copies = plane.engine.layout.keys.filter { $0.kind == kind }
        XCTAssertEqual(copies.count, 2, "\(kind)")
        var pictures: [Data] = []
        for (copy, other) in [(copies[0], copies[1]), (copies[1], copies[0])] {
            let point = CGPoint(x: copy.frame.midX, y: copy.frame.midY)
            plane.engine.touchBegan(id: 1, at: point)
            let picture = render(plane, dark: true)
            pictures.append(picture)
            try XCTAssertEqual(crop(picture, to: other.frame), crop(idle, to: other.frame), "\(kind)")
            try XCTAssertNotEqual(crop(picture, to: copy.frame), crop(idle, to: copy.frame), "\(kind)")
            plane.engine.touchCancelled(id: 1)
            XCTAssertEqual(render(plane, dark: true), idle)
        }
        XCTAssertNotEqual(pictures[0], pictures[1])
    }

    private func crop(_ picture: Data, to frame: CGRect) throws -> Data {
        let image = try XCTUnwrap(UIImage(data: picture)?.cgImage)
        let pixels = CGRect(x: frame.minX * 2, y: frame.minY * 2, width: frame.width * 2, height: frame.height * 2)
        return try XCTUnwrap(UIImage(cgImage: XCTUnwrap(image.cropping(to: pixels.integral))).pngData())
    }

    func testRenderKeypads() throws {
        guard let dir = ProcessInfo.processInfo.environment["HEX_RENDER_DIR"] else {
            throw XCTSkip("set HEX_RENDER_DIR to render")
        }
        let postures: [(String, CGFloat, KeyboardPosture)] = [
            ("wide", 951, .unfoldedWide), ("inset", 801, .unfoldedWide), ("tall", 669, .unfoldedTall),
            ("phone", 402, .phone), ("turned", 874, .phone)
        ]
        for (name, width, posture) in postures {
            for (kind, type) in [("text", UIKeyboardType.default), ("decimal", .decimalPad)] {
                for dark in [false, true] {
                    let plane = makePlane(type, width: width, posture: posture, language: dark ? .russian : .english)
                    plane.palette = FullKeyboardPalette(isDark: dark)
                    plane.overrideUserInterfaceStyle = dark ? .dark : .light
                    let file = URL(fileURLWithPath: dir).appendingPathComponent("\(name)-\(kind)-\(dark).png")
                    try render(plane, dark: dark).write(to: file)
                }
            }
        }
    }
}
