import SwiftUI

struct KeyboardPlacementSection: View {
    @Binding var dictationOnLeft: Bool
    @Binding var showEnglishCornerHints: Bool
    @Binding var hintsOnLeft: Bool
    @Binding var suggestions: WordSuggestionPlacement

    var body: some View {
        SettingsSectionHeader(title: "Placement")
        SettingsCard {
            sideRow(String(localized: "Dictation key"), onLeft: $dictationOnLeft)
            SettingsDivider()
            SettingsToggleRow(
                title: String(localized: "Show corner hints"),
                detail: String(localized: "Numbers and symbols on English keys. Shortcuts work either way."),
                isOn: $showEnglishCornerHints,
                allowsLabelTap: true
            )
            .accessibilityIdentifier("keyboard.showEnglishCornerHints")
            SettingsDivider()
            sideRow(String(localized: "Hint position"), onLeft: $hintsOnLeft)
            SettingsDivider()
            let title = String(localized: "Word suggestions")
            SettingsAdaptiveRow(title: title, detail: String(localized: "Position of the best match")) {
                SettingsSegments(
                    items: WordSuggestionPlacement.allCases,
                    selected: suggestions,
                    label: \.label,
                    onSelect: { suggestions = $0 },
                    accessibilityContext: title
                )
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .accessibilityElement(children: .contain)
        }
    }

    private func sideRow(_ title: String, onLeft: Binding<Bool>) -> some View {
        SettingsAdaptiveRow(title: title) {
            SettingsSegments(
                items: [WordSuggestionPlacement.left, .right],
                selected: onLeft.wrappedValue ? .left : .right,
                label: \.label,
                onSelect: { onLeft.wrappedValue = $0 == .left },
                accessibilityContext: title
            )
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .accessibilityElement(children: .contain)
    }
}

private extension WordSuggestionPlacement {
    var label: String {
        switch self {
        case .left: String(localized: "Left")
        case .automatic: String(localized: "Auto")
        case .right: String(localized: "Right")
        }
    }
}
