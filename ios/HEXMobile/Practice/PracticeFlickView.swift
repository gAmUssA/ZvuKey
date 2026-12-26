import SwiftUI

struct PracticeFlickExample: Equatable {
    let letter: String
    let symbol: String

    init?(layout: KeyboardLayout, language: KeyboardLanguage) {
        let letters = language == .russian ? ["ю"] : ["e", "a"]
        for letter in letters {
            if let hint = layout.key(.character(letter))?.hint {
                self.letter = letter
                symbol = hint
                return
            }
        }
        return nil
    }

    var spokenSymbol: String {
        switch symbol {
        case "—": String(localized: "em dash")
        case "@": String(localized: "at sign")
        default: symbol
        }
    }
}

struct PracticeFlickView: View {
    @Environment(\.dynamicTypeSize) private var typeSize
    @AccessibilityFocusState private var resultFocused: Bool
    let practice: KeyboardPractice
    let instruction: LocalizedStringKey

    var body: some View {
        let choices = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(spacing: 4)) : AnyLayout(HStackLayout(spacing: 4))
        choices {
            languageButton(.english)
            languageButton(.russian)
        }
        .padding(4)
        .background(HexTheme.layer01, in: RoundedRectangle(cornerRadius: 14))
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Practice language")

        if let example = practice.flickExample {
            let guide = typeSize.isAccessibilitySize
                ? AnyLayout(VStackLayout(alignment: .leading)) : AnyLayout(HStackLayout(spacing: 16))
            guide {
                keycap(example)
                explanation(example)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if !practice.matched {
                Button { practice.insertFlickExample() } label: {
                    Text("Insert “\(example.symbol)” without a gesture")
                        .frame(minHeight: 44)
                        .contentShape(Rectangle())
                }
                .accessibilityLabel("Insert \(example.spokenSymbol) without a gesture")
                .accessibilityIdentifier("practice.flick.insert")
            } else if !practice.showsKeys {
                Button { practice.start(.flicks) } label: {
                    Text("Try again").frame(minHeight: 44).contentShape(Rectangle())
                }
            }
        } else {
            Text("No corner symbol is available on this layout. Try another language or skip this lesson.")
        }
    }

    private func languageButton(_ language: KeyboardLanguage) -> some View {
        let selected = language == practice.language
        return Button { practice.selectFlickLanguage(language) } label: {
            HStack(spacing: 6) {
                if selected { Image(systemName: "checkmark").accessibilityHidden(true) }
                Text(verbatim: language.displayName)
            }
            .font(.subheadline.weight(.medium))
            .frame(maxWidth: .infinity, minHeight: 44)
            .background(selected ? HexTheme.agentBlue : .clear, in: RoundedRectangle(cornerRadius: 10))
            .foregroundStyle(selected ? HexTheme.textContrast : HexTheme.textBase)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
        .accessibilityIdentifier("practice.flick.language.\(language.rawValue)")
    }

    private func keycap(_ example: PracticeFlickExample) -> some View {
        VStack(spacing: 4) {
            Text(verbatim: example.letter)
                .font(.system(size: 31))
                .frame(width: 62, height: 68)
                .background(Color.white.opacity(0.19), in: RoundedRectangle(cornerRadius: 12))
                .overlay(alignment: practice.keyHintsOnLeft ? .topLeading : .topTrailing) {
                    Text(verbatim: example.symbol)
                        .font(.system(size: 15, weight: .medium))
                        .padding(.horizontal, 6)
                        .padding(.top, 2)
                }
            Image(systemName: "arrow.down").foregroundStyle(HexTheme.agentBlue)
        }
        .accessibilityHidden(true)
    }

    @ViewBuilder
    private func explanation(_ example: PracticeFlickExample) -> some View {
        if practice.matched {
            Label("You typed “\(example.symbol)”", systemImage: "checkmark.circle.fill")
                .foregroundStyle(HexTheme.success)
                .accessibilityLabel("You typed \(example.spokenSymbol)")
                .accessibilityIdentifier("practice.flick.success")
                .accessibilityFocused($resultFocused)
                .onAppear { resultFocused = practice.voiceOver }
        } else if !practice.keyFlicks {
            Text("Key flicks are off. Try the symbol here without changing your settings.")
        } else if practice.voiceOver {
            Text("With VoiceOver on, use the button below to try the symbol.")
        } else {
            VStack(alignment: .leading, spacing: 6) {
                Text("Pull \(example.letter) down a little, then lift to type “\(example.symbol)”.")
                    .font(.headline)
                if practice.text.isEmpty {
                    Text(instruction).foregroundStyle(HexTheme.textMuted)
                } else {
                    Text("Try again from the middle of the key. Lift before you reach the next row.")
                        .foregroundStyle(HexTheme.textMuted)
                }
            }
        }
    }
}
