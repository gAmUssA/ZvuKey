import SwiftUI

struct ModelFilesCard: View {
    let downloads: GigaAMDownloads
    let ultra: ParakeetUltraDownload
    @Environment(\.scenePhase) private var scenePhase
    @State private var usage: ModelFileUsage?
    @State private var expanded = false

    private struct Revision: Equatable {
        let speech: Int
        let grammar: Int
        let punctuation: Int
        let transferring: Bool
    }

    private var revision: Revision? {
        guard scenePhase == .active else { return nil }
        return Revision(
            speech: downloads.fileRevision, grammar: RussianDownloads.grammar.fileRevision,
            punctuation: RussianDownloads.punctuation.fileRevision, transferring: transferring
        )
    }

    private var transferring: Bool {
        if case .downloading = ultra.state { return true }
        if case .downloading = KeyboardParakeetDownload.shared.state { return true }
        if CompactUltraModel.included, CompactUltraDownload.shared.progress != nil { return true }
        return downloads.downloading != nil || downloads.preparingKeyboard ||
            RussianDownloads.grammar.progress != nil || RussianDownloads.punctuation.progress != nil ||
            KeyboardPackDownload.tiny.progress != nil || KeyboardPackDownload.rumble.progress != nil
    }

    var body: some View {
        let requested = revision
        SettingsCard {
            DisclosureGroup(isExpanded: $expanded) {
                if let usage { breakdown(usage) }
            } label: {
                VStack(alignment: .leading, spacing: 10) {
                    SettingsAdaptiveRow {
                        Text("Model files").font(.headline)
                    } control: {
                        Text(Self.summary(for: usage, transferring: transferring))
                            .font(.headline).monospacedDigit()
                    }
                    if let usage, usage.bytes > 0 {
                        segments(usage)
                    }
                    if transferring {
                        Text("Sizes update when transfers finish.")
                            .font(.footnote)
                            .foregroundStyle(HexTheme.textMuted)
                    }
                }
                .padding(.vertical, 4)
                .frame(minHeight: 44)
                .contentShape(Rectangle())
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("model-files.summary")
            }
            .tint(HexTheme.textMuted)
            .foregroundStyle(HexTheme.textBase)
            .multilineTextAlignment(.leading)
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
        }
        .task(id: requested) {
            guard requested != nil else { return }
            let updated = await ModelFileUsage.current()
            guard !Task.isCancelled, revision == requested else { return }
            usage = updated
        }
    }

    static func summary(for usage: ModelFileUsage?, transferring: Bool) -> String {
        guard let usage else { return String(localized: "Checking sizes…") }
        if usage.entries.isEmpty {
            if transferring { return String(localized: "Downloading…") }
            return usage.hasUnavailableFiles ? String(localized: "Unavailable") : String(localized: "No downloads")
        }
        let size = KeyboardParakeetDownload.format(usage.bytes)
        return usage.isSubtotal ? String(localized: "Subtotal \(size)") : size
    }

    private func segments(_ usage: ModelFileUsage) -> some View {
        let entries = usage.entries.filter { $0.bytes > 0 }
        return GeometryReader { geometry in
            let width = max(0, geometry.size.width - 3 * CGFloat(entries.count - 1))
            HStack(spacing: 3) {
                ForEach(entries) { entry in
                    RoundedRectangle(cornerRadius: 2)
                        .fill(entry.id.color)
                        .frame(width: width * CGFloat(entry.bytes) / CGFloat(usage.bytes))
                }
            }
            .clipShape(Capsule())
        }
        .frame(height: 12)
        .accessibilityHidden(true)
    }

    private func breakdown(_ usage: ModelFileUsage) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            ForEach(usage.entries) { entry in
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    RoundedRectangle(cornerRadius: 3)
                        .fill(entry.id.color)
                        .frame(width: 11, height: 11)
                        .accessibilityHidden(true)
                    SettingsAdaptiveRow {
                        VStack(alignment: .leading, spacing: 3) {
                            Text(entry.id.name)
                            if entry.incomplete {
                                Text("Incomplete").font(.footnote).foregroundStyle(HexTheme.textMuted)
                            }
                        }
                    } control: {
                        Text(KeyboardParakeetDownload.format(entry.bytes))
                            .monospacedDigit()
                    }
                }
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("model-files." + entry.id.rawValue)
            }
            if usage.hasUnavailableFiles {
                Text("Some files couldn’t be checked. Reopen this page to try again.")
                    .font(.footnote)
            }
            if !usage.entries.isEmpty {
                Divider()
                Text("Excludes Apple’s language files and temporary download files. Copies may share space on disk.")
                    .font(.footnote)
                    .foregroundStyle(HexTheme.textMuted)
            } else if !usage.hasUnavailableFiles {
                Text("Downloaded models and Russian text packs will appear here.")
                    .font(.footnote)
                    .foregroundStyle(HexTheme.textMuted)
            }
        }
        .font(.subheadline)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.top, 12)
        .padding(.bottom, 4)
    }
}

private extension ModelFileUsage.Item {
    var name: String {
        switch self {
        case .english: DictationRecognizer.parakeetV2.name
        case .ultra: DictationRecognizer.parakeetUltra.name
        case .tinyASR: DictationRecognizer.tinyASRLite.name
        case .rumble: DictationRecognizer.rumble2Flash.name
        case .compactUltra: DictationRecognizer.compactUltra.name
        case .appDev: String(localized: "GigaAM Dev · app")
        case .keyboardDev: String(localized: "Dev · keyboard copy")
        case .multilingual: GigaAMModel.multilingual.name
        case .grammar: RussianPackKind.grammar.name
        case .punctuation: RussianPackKind.punctuation.name
        }
    }

    var color: Color {
        switch self {
        case .english: .cyan
        case .ultra: .indigo
        case .tinyASR: .yellow
        case .rumble: .mint
        case .compactUltra: .teal
        case .appDev: Color(red: 0.47, green: 0.73, blue: 1)
        case .keyboardDev: Color(red: 0.70, green: 0.60, blue: 0.99)
        case .multilingual: Color(red: 0.38, green: 0.85, blue: 0.75)
        case .grammar: Color(red: 1, green: 0.70, blue: 0.39)
        case .punctuation: Color(red: 0.98, green: 0.50, blue: 0.59)
        }
    }
}
