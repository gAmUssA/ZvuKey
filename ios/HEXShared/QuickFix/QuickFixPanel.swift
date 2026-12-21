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
            if result.source == .onDeviceModel { return String(localized: "On-device model") }
            return String(localized: "Basic check on this device")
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
                if let correction = result.correction {
                    block(String(localized: "Suggestion"), text: Self.highlight(correction, comparedTo: edit.text))
                        .accessibilityIdentifier("quickFix.suggestion")
                } else {
                    Label("No suggested changes", systemImage: "checkmark.circle")
                        .font(.headline)
                }
                original(edit)
            }
        case .idle, .applied:
            EmptyView()
        }
    }

    private func original(_ edit: QuickFixEdit) -> some View {
        let title = edit.selected ? String(localized: "Selected text") : String(localized: "Sentence before the cursor")
        let text = correction.map { Self.highlight(edit.text, comparedTo: $0, removed: true) }
        return block(title, text: text ?? AttributedString(edit.text))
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
