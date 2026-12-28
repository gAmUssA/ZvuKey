import SwiftUI

/// Shared by the keyboard and dictation bar. The review never asks the host for more text.
struct QuickFixPanel: View {
    @ObservedObject var session: QuickFixSession
    let compact: Bool

    private var correction: String? {
        session.phase.correction
    }

    private var title: LocalizedStringKey {
        if session.phase.isLayout { return "Fix Layout" }
        return session.phase.isRewrite ? "Rewrite" : "Quick Fix"
    }

    private var canGoBack: Bool { session.phase.isRewrite || session.phase.isLayout }

    private var subtitle: LocalizedStringKey {
        switch session.phase {
        case .layout where compact && session.layoutChoices.count > 1:
            return "Scroll for more"
        case .rewrite(_, .suggestion(_, .model)):
            return "On-device model"
        case .rewrite(_, .suggestion(_, .rules)):
            return "Built-in phrases"
        case .result(let result):
            switch result.source {
            case .onDeviceModel: return "On-device model"
            case .basic:
                return result.note == nil ? "Basic check on this device" : "On this device"
            case .russianSpelling: return "Russian spelling"
            case .russianForms: return "Russian word forms"
            case .russianGrammar: return "Russian grammar · Proofbird"
            case .russianDictation: return "Russian dictation"
            case .englishDictation: return "English spelling"
            }
        default:
            return "On this device"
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
            .id(canGoBack)
        }
        .background(Color(uiColor: .secondarySystemBackground))
        .accessibilityAction(.escape) {
            if canGoBack { session.backToCheck() } else { session.dismiss() }
        }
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
                Text(title).font(.headline)
                ViewThatFits(in: .horizontal) {
                    Text(subtitle).fixedSize()
                    if case let .result(result) = session.phase, result.source == .basic, result.note == nil {
                        Text("Basic check").fixedSize()
                        Text("On iPhone")
                    } else {
                        Text(subtitle)
                    }
                }
                .font(.caption).foregroundStyle(.secondary)
            }
            .lineLimit(1)
            .minimumScaleFactor(0.75)
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isHeader)
            Spacer(minLength: 0)
            if session.canFixLayout {
                FixLayoutButton(action: session.fixLayout)
                    .padding(.trailing, correction == nil && !session.canRewrite ? 12 : 4)
            }
            if session.canRewrite || canGoBack {
                QuickFixRewriteButton(session: session)
                    .padding(.trailing, correction == nil ? 12 : 4)
            }
            if correction != nil {
                ViewThatFits(in: .horizontal) {
                    Button(action: session.apply) {
                        Text("Apply").frame(minWidth: 22, minHeight: 30)
                    }
                    .fixedSize()
                    Button(action: session.apply) {
                        Image(systemName: "checkmark")
                            .fontWeight(.semibold)
                            .frame(minWidth: 24, minHeight: 30)
                    }
                }
                .buttonStyle(.borderedProminent)
                .buttonBorderShape(.capsule)
                .layoutPriority(1)
                .accessibilityLabel("Apply")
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
        case let .layout(_, selected):
            QuickFixLayoutChoices(
                choices: session.layoutChoices, selected: selected.layout,
                compact: compact, choose: session.selectLayout
            )
            if let edit = session.edit { original(edit) }
        case let .rewrite(_, response):
            if let edit = session.edit {
                switch response {
                case let .suggestion(shorter, source):
                    block("Shorter version", text: Self.highlight(shorter, comparedTo: edit.text))
                        .accessibilityIdentifier("quickFix.rewrite.suggestion")
                    original(edit)
                    QuickFixRewriteSummary(original: edit.text, shorter: shorter, source: source)
                case let .unavailable(problem):
                    Label("No rewrite offered", systemImage: "info.circle").font(.headline)
                    Text(problem.explanation).font(.subheadline).foregroundStyle(.secondary)
                        .accessibilityIdentifier("quickFix.rewrite.reason")
                    original(edit)
                case nil:
                    HStack {
                        ProgressView()
                        Text("Rewriting…")
                    }
                    original(edit)
                }
            }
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
                    block("Suggestion", text: Self.highlight(correction, comparedTo: edit.text))
                        .accessibilityIdentifier("quickFix.suggestion")
                } else if let note = result.note {
                    Label("Basic checks only", systemImage: "info.circle")
                        .font(.headline)
                    explanation(note)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                } else {
                    Label("No suggested changes", systemImage: "checkmark.circle")
                        .font(.headline)
                }
                original(edit)
            }
        case .idle, .suggested, .applied:
            EmptyView()
        }
    }

    @ViewBuilder private func explanation(_ note: QuickFixChecker.Note) -> some View {
        switch note {
        case .noPack:
            Text("For more sentence checks, open ZvuKey → Keyboard → Quick Fix and download Russian grammar.")
        case .sentence:
            Text("Select one short Russian phrase without names, numbers or emoji.")
        case .limited:
            Text("Russian grammar is temporarily unavailable. Basic checks still work.")
        case .repair:
            Text("ZvuKey couldn’t read the grammar pack. Remove it in Keyboard settings and download it again.")
        }
    }

    @ViewBuilder private func original(_ edit: QuickFixEdit) -> some View {
        let title = originalTitle(edit)
        let text = session.phase.isLayout ? nil : correction.map {
            Self.highlight(edit.text, comparedTo: $0, removed: true)
        }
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

    private func originalTitle(_ edit: QuickFixEdit) -> LocalizedStringKey {
        if case .result(let result) = session.phase,
           result.source == .russianDictation || result.source == .englishDictation {
            return "Dictated text"
        }
        return edit.selected ? "Selected text" : "Sentence before the cursor"
    }

    private func block(_ title: LocalizedStringKey, text: AttributedString) -> some View {
        VStack(alignment: .leading, spacing: compact ? 1 : 4) {
            Text(title).font((compact ? Font.caption : .subheadline).weight(.medium)).foregroundStyle(.secondary)
            Text(text).font(compact ? .callout : .body).fixedSize(horizontal: false, vertical: true)
        }
        .accessibilityElement(children: .combine)
    }
}

extension QuickFixPanel {
    /// Show an inserted comma without crossing out the word beside it. If only
    /// spacing changed, compare intact words so «Привет !» still shows an edit.
    static func highlight(
        _ text: String, comparedTo original: String, removed: Bool = false
    ) -> AttributedString {
        let words = text.split(whereSeparator: \.isWhitespace)
        let prior = original.split(whereSeparator: \.isWhitespace)
        let pieces = words.flatMap(separateMark)
        let before = prior.flatMap(separateMark)
        let spacing = pieces == before
        let tokens = spacing ? words : pieces
        let differences = tokens.difference(from: spacing ? prior : before)
        let added = Set(differences.insertions.compactMap { change -> Int? in
            guard case .insert(let index, _, _) = change else { return nil }
            return index
        })
        var result = AttributedString()
        var cursor = text.startIndex
        for (index, word) in tokens.enumerated() {
            result += AttributedString(String(text[cursor..<word.startIndex]))
            var span = AttributedString(String(word))
            if added.contains(index) {
                // An underline below a comma can look like an extra period.
                let mark = word.count == 1 && word.first?.isPunctuation == true
                if mark {
                    span.backgroundColor = Color.yellow.opacity(0.25)
                }
                if removed {
                    span.strikethroughStyle = .single
                } else {
                    span.inlinePresentationIntent = .stronglyEmphasized
                    if !mark { span.underlineStyle = .single }
                }
            }
            result += span
            cursor = word.endIndex
        }
        result += AttributedString(String(text[cursor...]))
        return result
    }

    private static func separateMark(_ word: Substring) -> [Substring] {
        guard word.count > 1, let mark = word.last, ",.!?".contains(mark),
              word.dropLast().last?.isLetter == true else { return [word] }
        return [word.dropLast(), word.suffix(1)]
    }
}

/// Mounted outside the dictation well's hold gesture so Quick Fix cannot start the microphone.
struct QuickFixBarButton: View {
    @ObservedObject var session: QuickFixSession
    let fill: Color
    let foreground: Color

    var body: some View {
        if session.offered {
            let action = session.action
            Button(action: session.tap) {
                Label {
                    Text(action.title)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                } icon: {
                    Image(systemName: action == .undo ? "arrow.uturn.backward" : action.symbol)
                }
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(foreground)
                .frame(width: 112, height: 36)
                .background(fill, in: Capsule())
                .frame(minHeight: 44)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(action.label)
            .accessibilityHint(action.hint ?? "")
            .accessibilityIdentifier(action.identifier)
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
