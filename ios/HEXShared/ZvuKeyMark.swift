import SwiftUI
import UIKit

/// One vector drawing for the UIKit key, SwiftUI dictation bar and app.
/// The 736-unit square is the visible part of AppIcon.icon, without its padding.
struct ZvuKeyMark: View {
    let size: CGFloat
    var color: Color = HexTheme.textBase
    var isActive = false

    static func sessionValue(isActive: Bool) -> String {
        isActive ? String(localized: "Microphone session active") : String(localized: "Microphone session off")
    }

    var body: some View {
        Canvas { context, canvas in
            context.withCGContext { drawing in
                let rect = CGRect(origin: .zero, size: canvas)
                Self.draw(in: drawing, rect: rect, ink: UIColor(color), isActive: isActive)
            }
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }

    private static let red = UIColor(red: 238 / 255, green: 56 / 255, blue: 42 / 255, alpha: 1)
    private static let tile = CGPath(
        roundedRect: CGRect(x: 0, y: 0, width: 736, height: 736),
        cornerWidth: 176, cornerHeight: 176, transform: nil
    )
    private static let waveform: CGPath = {
        let path = CGMutablePath()
        // Preserve the asymmetric spacing and heights of the five bars in the icon.
        let bars: [(CGFloat, CGFloat)] = [(103, 172), (201, 322), (328, 432), (443, 266), (547, 172)]
        for (offset, height) in bars {
            let bar = CGRect(x: offset, y: 368 - height / 2, width: 80, height: height)
            path.addRoundedRect(in: bar, cornerWidth: 40, cornerHeight: 40)
        }
        return path
    }()

    /// Off shows only the five bars, with less surrounding space at small sizes.
    static func draw(in context: CGContext, rect: CGRect, ink: UIColor, isActive: Bool) {
        let side = min(rect.width, rect.height)
        guard side > 0 else { return }
        context.saveGState()
        let scale = side / (isActive ? 736 : 608)
        context.translateBy(x: rect.midX, y: rect.midY)
        context.scaleBy(x: scale, y: scale)
        context.translateBy(x: -368, y: -368)
        if isActive {
            context.setFillColor(red.cgColor)
            context.addPath(tile)
            context.fillPath()
        }
        context.setFillColor((isActive ? UIColor.white : ink).cgColor)
        context.addPath(waveform)
        context.fillPath()
        context.restoreGState()
    }
}
