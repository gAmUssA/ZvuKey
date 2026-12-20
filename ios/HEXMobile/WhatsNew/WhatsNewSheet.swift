import SwiftUI

struct WhatsNewSheet: View {
    let release: WhatsNewRelease
    let tryKeyboard: () -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                Text("What’s new in ZvuKey")
                    .font(.largeTitle.bold())
                    .accessibilityAddTraits(.isHeader)
                PhoneticGreeting()
                ForEach(release.items) { item in
                    HStack(alignment: .firstTextBaseline, spacing: 14) {
                        Image(systemName: item.symbol)
                            .font(.title3)
                            .frame(width: 28)
                            .foregroundStyle(HexTheme.agentBlue)
                            .accessibilityHidden(true)
                        VStack(alignment: .leading, spacing: 5) {
                            Text(item.title).font(.headline)
                            Text(item.detail)
                                .foregroundStyle(HexTheme.textMuted)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
            }
            .frame(maxWidth: 500, alignment: .leading)
            .padding(.top, 32)
            .padding(.horizontal, 22)
            .padding(.bottom, 20)
        }
        .scrollBounceBehavior(.basedOnSize)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            VStack(spacing: 2) {
                OnboardingPrimaryButton(title: "Try ZvuKey", action: tryKeyboard)
                    .accessibilityIdentifier("news.practice")
                OnboardingQuietButton(title: "Done") { dismiss() }
            }
            .frame(maxWidth: 500)
            .padding(.horizontal, 22)
            .padding(.top, 10)
            .frame(maxWidth: .infinity)
            .background(HexTheme.bgDeep)
        }
        .presentationDragIndicator(.visible)
        .presentationBackground(HexTheme.bgDeep)
        .preferredColorScheme(.dark)
    }
}
