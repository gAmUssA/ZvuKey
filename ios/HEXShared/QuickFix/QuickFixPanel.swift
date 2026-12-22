import SwiftUI

/// Shared by the keyboard and dictation bar. The review never asks the host for more text.
struct QuickFixPanel: View {
    @ObservedObject var session: QuickFixSession
    let compact: Bool

    private var correction: String? {
        guard case .result(let result) = session.phase else { return nil }
        return result.correction
    }

    private var subtitle: String {
        switch session.phase {
        case .result(let result):
            switch result.source {
            case .onDeviceModel: return String(localized: "On-device model")
            case .basic: return String(localized: "Basic check on this device")
            case .russianSpelling: return String(localized: "Russian spelling")
            case .russianForms: return String(localized: "Russian word forms")
            case .russianGrammar: return String(localized: "Russian grammar · Proofbird")
            }
        default:
            return String(localized: "On this device")
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            toolbar
            Divider()
            ScrollView {
                VStack(alignment: .leading, spacing: compact ? 5 : 14) {
                    content
                }
                .padding(.horizontal, 16)
                .padding(.vertical, compact ? 5 : 14)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .scrollBounceBehavior(.basedOnSize)
        }
        .background(Color(uiColor: .secondarySystemBackground))
        .accessibilityAction(.escape) { session.dismiss() }
    }

    private var toolbar: some View {
        HStack(spacing: 4) {
            Button(action: session.dismiss) {
                Image(systemName: "xmark")
                    .font(.body.weight(.medium))
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Dismiss")
            .accessibilityIdentifier("quickFix.dismiss")
            VStack(alignment: .leading, spacing: 1) {
                Text("Quick Fix").font(.headline)
                Text(subtitle).font(.caption).foregroundStyle(.secondary)
            }
            .lineLimit(1)
            .minimumScaleFactor(0.75)
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isHeader)
            Spacer(minLength: 0)
            if correction != nil {
                Button("Apply", action: session.apply)
                    .buttonStyle(.borderedProminent)
                    .buttonBorderShape(.capsule)
                    .frame(minHeight: 44)
                    .accessibilityIdentifier("quickFix.apply")
                    .padding(.trailing, 12)
            }
        }
        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
        .padding(.vertical, 3)
    }

    @ViewBuilder private var content: some View {
        switch session.phase {
        case .checking:
            HStack {
                ProgressView()
                Text("Checking grammar…")
            }
            if let edit = session.edit { original(edit) }
        case .unavailable(let reason):
            switch reason {
            case .selectText:
                Text("Select some text or put the cursor at the end of a sentence.")
            case .tooLong:
                Text("Select up to \(QuickFixChecker.limit) characters to check at a time.")
            case .literal:
                Text("Select just the words you want to check. Leave out links, code and contact details.")
            }
        case .result(let result):
            if let edit = session.edit {
                if result.choices.count > 1 {
                    QuickFixChoices(result: result, compact: compact, preview: session.preview)
                } else if let correction = result.correction {
                    block(String(localized: "Suggestion"), text: Self.highlight(correction, comparedTo: edit.text))
                        .accessibilityIdentifier("quickFix.suggestion")
                } else {
                    Label("No suggested changes", systemImage: "checkmark.circle")
                        .font(.headline)
                    if let note = result.note {
                        explanation(note)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }
                original(edit)
            }
        case .idle, .applied:
            EmptyView()
        }
    }

    @ViewBuilder private func explanation(_ note: QuickFixChecker.Note) -> some View {
        switch note {
        case .noPack:
            Text("For more sentence checks, open ZvuKey → Keyboard → Quick Fix and download Russian grammar.")
        case .sentence:
            Text("Try one Russian word or a complete sentence like “Дети играет в парке.”")
        case .limited:
            Text("Russian grammar is temporarily unavailable. Basic checks still work.")
        case .repair:
            Text("ZvuKey couldn’t read the grammar pack. Remove it in Keyboard settings and download it again.")
        }
    }

    @ViewBuilder private func original(_ edit: QuickFixEdit) -> some View {
        let title = edit.selected ? String(localized: "Selected text") : String(localized: "Sentence before the cursor")
        let text = correction.map { Self.highlight(edit.text, comparedTo: $0, removed: true) }
        if compact, case .result(let result) = session.phase, result.choices.count > 1 {
            HStack {
                Text(title).font(.caption).foregroundStyle(.secondary)
                Text(text ?? AttributedString(edit.text)).font(.callout)
            }
            .accessibilityElement(children: .combine)
        } else {
            block(title, text: text ?? AttributedString(edit.text))
        }
    }

    private func block(_ title: String, text: AttributedString) -> some View {
        VStack(alignment: .leading, spacing: compact ? 1 : 4) {
            Text(title).font((compact ? Font.caption : .subheadline).weight(.medium)).foregroundStyle(.secondary)
            Text(text).font(compact ? .callout : .body).fixedSize(horizontal: false, vertical: true)
        }
        .accessibilityElement(children: .combine)
    }

    /// Emphasize whole changed words so inserted spaces and small edits are easy to spot.
    /// Walk the original slices to keep punctuation, whitespace and line breaks intact.
    private static func highlight(
        _ text: String, comparedTo original: String, removed: Bool = false
    ) -> AttributedString {
        let words = text.split(whereSeparator: \.isWhitespace)
        let differences = words.difference(from: original.split(whereSeparator: \.isWhitespace))
        let added = Set(differences.insertions.compactMap { change -> Int? in
            guard case .insert(let index, _, _) = change else { return nil }
            return index
        })
        var result = AttributedString()
        var cursor = text.startIndex
        for (index, word) in words.enumerated() {
            result += AttributedString(String(text[cursor..<word.startIndex]))
            var span = AttributedString(String(word))
            if added.contains(index) {
                if removed {
                    span.strikethroughStyle = .single
                } else {
                    span.inlinePresentationIntent = .stronglyEmphasized
                    span.underlineStyle = .single
                }
            }
            result += span
            cursor = word.endIndex
        }
        result += AttributedString(String(text[cursor...]))
        return result
    }
}

/// Mounted outside the dictation well's hold gesture so Quick Fix cannot start the microphone.
struct QuickFixBarButton: View {
    @ObservedObject var session: QuickFixSession
    let fill: Color
    let foreground: Color

    var body: some View {
        if session.offered {
            let undo = session.phase == .applied
            Button(action: session.tap) {
                Label {
                    Text(undo ? "Undo" : "Quick Fix")
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                } icon: {
                    Image(systemName: undo ? "arrow.uturn.backward" : "text.badge.checkmark")
                }
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(foreground)
                .frame(width: 112, height: 36)
                .background(fill, in: Capsule())
                .frame(minHeight: 44)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(undo ? "Undo Quick Fix" : "Quick Fix")
            .accessibilityHint(undo ? "" : "Checks selected text or the sentence before the cursor on this device.")
            .accessibilityIdentifier(undo ? "quickFix.undo" : "quickFix.check")
        }
    }
}

/// Reserve one row for alternatives so a writer can always compare the original below it.
struct QuickFixChoices: View {
    let result: QuickFixChecker.Result
    let compact: Bool
    let preview: (String) -> Void

    var body: some View {
        ViewThatFits(in: .horizontal) {
            if !compact { row(tight: false) }
            row(tight: true)
            ScrollView(.horizontal) { row(tight: true) }
                .scrollBounceBehavior(.basedOnSize)
                .fixedSize(horizontal: false, vertical: true)
        }
        .accessibilityIdentifier("quickFix.choices")
    }

    private func row(tight: Bool) -> some View {
        HStack(spacing: tight ? 5 : 8) {
            ForEach(result.choices, id: \.self) { word in
                let selected = word == result.correction
                Button {
                    preview(word)
                } label: {
                    HStack(spacing: 4) {
                        if selected { Image(systemName: "checkmark").accessibilityHidden(true) }
                        Text(verbatim: word)
                    }
                    .font((tight ? Font.subheadline : .body).weight(.medium))
                    .padding(.horizontal, tight ? 8 : 12)
                    .frame(minWidth: 44, minHeight: 44)
                    .foregroundStyle(selected ? .white : Color.primary)
                    .background(selected ? Color.accentColor : Color(uiColor: .tertiarySystemBackground),
                                in: RoundedRectangle(cornerRadius: 12))
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(selected ? .isSelected : [])
                .accessibilityHint("Previews this spelling. Tap Apply to replace the word.")
            }
        }
        .fixedSize(horizontal: true, vertical: false)
    }
}
