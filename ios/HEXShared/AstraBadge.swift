import SwiftUI
import UIKit

/// A separate hit target. Asking where a dictation ran must never stop
/// recording, change the provider, or undo an insertion.
@MainActor
final class AstraBadgeButton: UIButton {
    private let nameFont = UIFont.systemFont(ofSize: 13, weight: .medium)
    var source = DictationSource() {
        didSet {
            guard source != oldValue else { return }
            let image = source.status.flatMap { UIImage(systemName: $0.symbol,
                withConfiguration: UIImage.SymbolConfiguration(pointSize: 16, weight: .medium)) }
            setImage(image, for: .normal)
            setTitle(source.recognizer?.name, for: .normal)
            titleLabel?.font = nameFont
            titleLabel?.textAlignment = .center
            titleLabel?.numberOfLines = 2
            titleLabel?.lineBreakMode = .byWordWrapping
            titleLabel?.adjustsFontSizeToFitWidth = true
            titleLabel?.minimumScaleFactor = 0.8
            let label = source.label
            accessibilityLabel = label
            menu = label.map { title in
                UIMenu(title: title, children: [UIAction(title: String(localized: "OK")) { _ in }])
            }
            showsMenuAsPrimaryAction = label != nil
        }
    }

    var preferredWidth: CGFloat {
        guard let name = source.recognizer?.name else { return source.isEmpty ? 0 : 44 }
        let width = (name as NSString).size(withAttributes: [.font: nameFont]).width
        return ceil(width) + (source.status == nil ? 16 : 40)
    }
}

struct AstraBadge: UIViewRepresentable {
    let source: DictationSource
    let tint: Color

    init(source: DictationSource, tint: Color) {
        self.source = source
        self.tint = tint
    }

    init(status: AstraStatus, tint: Color) {
        self.init(source: .active(status), tint: tint)
    }

    func makeUIView(context: Context) -> AstraBadgeButton {
        AstraBadgeButton(type: .system)
    }

    func updateUIView(_ button: AstraBadgeButton, context: Context) {
        button.source = source
        button.tintColor = UIColor(tint)
    }

    func sizeThatFits(_ proposal: ProposedViewSize, uiView: AstraBadgeButton, context: Context) -> CGSize? {
        let width = source.recognizer == nil ? 38 : min(uiView.preferredWidth, proposal.width ?? 128)
        return CGSize(width: width, height: 36)
    }
}
