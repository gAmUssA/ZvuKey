import SwiftUI

/// Settings › Labs › Don't suggest words: the words you chose Don't suggest for in the keyboard's
/// strip, each with a button that takes it back (`SuggestionBlockSettings`).
struct SuggestionBlocksEditor: View {
    private let settings = SuggestionBlockSettings()

    @State private var words: [String] = []

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            ForEach(words, id: \.self) { word in
                RemovableWordRow(word: word, removeLabel: "Suggest \(word) again") { remove(word) }
            }

            Text(words.isEmpty
                ? String(localized: "Hold a suggested word in the keyboard, then tap Don't suggest")
                : String(localized: "Tap × to have a word suggested again"))
                .font(.footnote)
                .foregroundStyle(HexTheme.textMuted)
                .fixedSize(horizontal: false, vertical: true)
        }
        .accessibilityIdentifier("suggestion-blocks")
        .onAppear { words = settings.words }
    }

    private func remove(_ word: String) {
        settings.unblock(word)
        words = settings.words
    }
}
