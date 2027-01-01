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
            if practice.language == .english {
                Text(instruction)
                    .font(.subheadline)
                    .foregroundStyle(HexTheme.textMuted)
                    .fixedSize(horizontal: false, vertical: true)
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
        Text(verbatim: example.letter)
            .font(.system(size: 31))
            .frame(width: 62, height: 68)
            .background(Color.white.opacity(0.19), in: RoundedRectangle(cornerRadius: 12))
            .overlay(alignment: practice.keyHintsOnLeft ? .topLeading : .topTrailing) {
                if practice.language != .english || practice.showEnglishCornerHints {
                    Text(verbatim: example.symbol)
                        .font(.system(size: 15, weight: .medium))
                        .padding(.horizontal, 6)
                        .padding(.top, 2)
                }
            }
            .accessibilityHidden(true)
    }

    private func shortcut(_ gesture: KeyboardSymbolGesture, _ text: LocalizedStringKey) -> some View {
        let done = practice.symbolGestures.contains(gesture)
        return Label {
            Text(text)
        } icon: {
            Image(systemName: done ? "checkmark.circle.fill" : gesture == .hold ? "hand.tap" : "arrow.down")
                .foregroundStyle(done ? HexTheme.success : HexTheme.agentBlue)
                .accessibilityHidden(true)
        }
        .accessibilityValue(done ? Text("Completed") : Text(""))
        .accessibilityIdentifier(gesture == .hold ? "practice.symbol.hold" : "practice.symbol.flick")
    }

    private func explanation(_ example: PracticeFlickExample) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            if practice.matched {
                Text("You typed “\(example.symbol)”")
                    .font(.headline)
                    .foregroundStyle(HexTheme.success)
                    .accessibilityLabel("You typed \(example.spokenSymbol)")
                    .accessibilityIdentifier("practice.flick.success")
                    .accessibilityFocused($resultFocused)
                    .onAppear { resultFocused = practice.voiceOver }
            } else {
                Text("Type “\(example.symbol)” with \(example.letter)").font(.headline)
                    .accessibilityLabel("Type \(example.spokenSymbol) with \(example.letter)")
            }
            if practice.voiceOver {
                if !practice.matched { Text("With VoiceOver on, use the button below to try the symbol.") }
            } else if practice.language == .english {
                shortcut(.hold, "Press and hold \(example.letter), then lift when “\(example.symbol)” is selected.")
                if practice.keyFlicks {
                    shortcut(.flick, "Or flick down on \(example.letter) and lift, like on iPad.")
                } else {
                    Text("To flick down like on iPad, turn on Key flicks in Keyboard.")
                }
            } else if practice.keyFlicks {
                shortcut(.flick, "Pull \(example.letter) down a little, then lift to type “\(example.symbol)”.")
                Text("Hold Russian letters for variants like ё. Flick down for symbols.")
                    .foregroundStyle(HexTheme.textMuted)
            } else if !practice.matched {
                Text("Key flicks are off. Try the symbol here without changing your settings.")
            }
            if practice.showsKeys, !practice.matched, !practice.text.isEmpty, practice.keyFlicks {
                Text("Try again from the middle of the key. Lift before you reach the next row.")
                    .foregroundStyle(HexTheme.textMuted)
            }
        }
    }
}
