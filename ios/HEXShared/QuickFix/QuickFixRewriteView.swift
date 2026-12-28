import SwiftUI

struct QuickFixRewriteButton: View {
    @ObservedObject var session: QuickFixSession

    var body: some View {
        Group {
            if session.phase.isRewrite || session.phase.isLayout {
                Button(action: session.backToCheck) {
                    Text("Back").frame(minWidth: 44, minHeight: 44).contentShape(Rectangle())
                }
                .accessibilityLabel("Back to Quick Fix")
                .accessibilityIdentifier(session.phase.isLayout ? "quickFix.layout.back" : "quickFix.rewrite.back")
            } else {
                Button(action: session.rewrite) {
                    ViewThatFits(in: .horizontal) {
                        Text("Rewrite").fixedSize()
                        Image(systemName: "pencil.line")
                    }
                    .frame(minWidth: 44, minHeight: 44)
                    .contentShape(Rectangle())
                }
                .accessibilityLabel("Rewrite")
                .accessibilityHint("Suggests a shorter version of your original message on this device.")
                .accessibilityIdentifier("quickFix.rewrite")
            }
        }
        .font(.subheadline.weight(.semibold))
        .lineLimit(1)
        .minimumScaleFactor(0.8)
        .layoutPriority(session.canFixLayout ? 0 : 2)
    }
}

struct QuickFixRewriteSummary: View {
    let original: String
    let shorter: String
    let source: QuickFixRewrite.Source

    var body: some View {
        let before = original.split(whereSeparator: \.isWhitespace).count
        let after = shorter.split(whereSeparator: \.isWhitespace).count
        VStack(alignment: .leading, spacing: 3) {
            Text("Word count \(before) → \(after)").font(.subheadline.weight(.medium))
            switch source {
            case .model:
                Text("Check that the shorter version still says what you mean.")
            case let .rules(reason):
                Text("A built-in rule shortened a phrase.")
                Text(reason.explanation)
            }
        }
        .font(.footnote)
        .foregroundStyle(.secondary)
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("quickFix.rewrite.summary")
    }
}

extension QuickFixRewrite.Problem {
    var explanation: LocalizedStringKey {
        switch self {
        case .device: "This device doesn’t have Apple’s on-device writing model."
        case .disabled: "Apple Intelligence is turned off."
        case .preparing: "Apple’s writing model is still getting ready. Try again later."
        case .language: "Apple’s writing model isn’t available for this language."
        case .mixed: "Mixed-language messages use built-in phrases only."
        case .scope: "Select one plain sentence with at least three words."
        case .timedOut: "The rewrite took too long. Try a shorter selection."
        case .declined: "Apple’s writing model declined this request."
        case .failed: "The on-device rewrite couldn’t finish. Try again later."
        case .noChange: "The model kept your original wording."
        case .unsafe: "ZvuKey rejected the model’s suggestion because it could change your meaning."
        }
    }
}
