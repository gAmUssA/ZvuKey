import SwiftUI

struct FixLayoutButton: View {
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            ViewThatFits(in: .horizontal) {
                Text("Fix Layout").fixedSize()
                Image(systemName: "arrow.left.arrow.right")
            }
            .frame(minWidth: 44, minHeight: 44)
            .contentShape(Rectangle())
        }
        .font(.subheadline.weight(.semibold))
        .accessibilityLabel("Fix Layout")
        .accessibilityHint("Shows the same keys on English and Russian layouts.")
        .accessibilityIdentifier("quickFix.layout")
    }
}

struct QuickFixLayoutChoices: View {
    let choices: [QuickFixLayout.Choice]
    let selected: QuickFixLayout
    let compact: Bool
    let choose: (QuickFixLayout) -> Void

    var body: some View {
        VStack(spacing: 4) {
            ForEach(choices, id: \.layout) { choice in
                let active = selected == choice.layout
                Button {
                    choose(choice.layout)
                } label: {
                    HStack(spacing: 10) {
                        Image(systemName: active ? "checkmark.circle.fill" : "circle")
                            .foregroundStyle(active ? Color.accentColor : .secondary)
                            .accessibilityHidden(true)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(verbatim: choice.direction).font(.caption).foregroundStyle(.secondary)
                            Text(verbatim: choice.text).font(compact ? .callout : .body)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .multilineTextAlignment(.leading)
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, compact ? 3 : 7)
                    .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                    .background(
                        active ? Color.accentColor.opacity(0.12) : .clear,
                        in: RoundedRectangle(cornerRadius: 10)
                    )
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(choice.direction)
                .accessibilityValue(choice.text)
                .accessibilityAddTraits(active ? .isSelected : [])
                .accessibilityIdentifier("quickFix.layout." + choice.layout.rawValue)
            }
        }
    }
}
