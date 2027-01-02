import SwiftUI

enum ModelDownloadStatus: Equatable {
    case unavailable
    case available
    case downloading(Double)
    case verifying
    case installed
    case incomplete
    case failed

    enum Group: CaseIterable {
        case attention, installed, available, unavailable

        var title: LocalizedStringKey {
            switch self {
            case .attention: "Needs attention"
            case .installed: "Installed"
            case .available: "Available to download"
            case .unavailable: "Not available on this iPhone"
            }
        }
    }

    init(
        available: Bool = true, progress: Double?, installed: Bool, hasFiles: Bool = false, failed: Bool = false
    ) {
        if !available {
            self = .unavailable
        } else if let progress {
            // The installer verifies and publishes the files after the last byte arrives.
            self = progress >= 1 ? .verifying : .downloading(progress)
        } else if installed {
            self = .installed
        } else if hasFiles {
            self = .incomplete
        } else {
            self = failed ? .failed : .available
        }
    }

    var group: Group {
        switch self {
        // Keep Cancel in reach while the installer is working, even when the list is scrolled.
        case .downloading, .verifying, .available: .available
        case .installed: .installed
        case .incomplete, .failed: .attention
        case .unavailable: .unavailable
        }
    }
}

extension RussianPackDownload {
    var status: ModelDownloadStatus {
        ModelDownloadStatus(
            available: available, progress: progress, installed: installed, hasFiles: hasFiles, failed: message != nil
        )
    }
}

extension GigaAMDownloads {
    func status(for model: GigaAMModel) -> ModelDownloadStatus {
        ModelDownloadStatus(
            progress: downloading == model ? progress : nil,
            installed: installed.contains(model),
            failed: failedDownload == model && errorMessage != nil
        )
    }
}

struct ModelDownloadGroup: Identifiable {
    enum Item: Hashable {
        case speech(GigaAMModel), grammar, punctuation
        case keyboard(KeyboardPack), compactUltra

        var name: String {
            switch self {
            case let .speech(model): model.name
            case let .keyboard(model): model.recognizer.name
            case .compactUltra: DictationRecognizer.compactUltra.name
            case .grammar: RussianPackKind.grammar.name
            case .punctuation: RussianPackKind.punctuation.name
            }
        }
    }

    let id: ModelDownloadStatus.Group
    let items: [Item]
    let transferring: Bool

    var title: LocalizedStringKey { transferring ? "Downloads" : id.title }

    static func notice(for entries: [(Item, ModelDownloadStatus)]) -> String? {
        let groups = sections(entries)
        if groups.contains(where: \.transferring) {
            for (item, status) in entries {
                switch status {
                case .downloading, .verifying: return item.name + " · " + status.menuDetail(available: "")
                default: continue
                }
            }
        }
        guard let issue = groups.first(where: { $0.id == .attention })?.items.first else { return nil }
        return issue.name + " · " + String(localized: "Needs attention")
    }

    static func sections(_ entries: [(Item, ModelDownloadStatus)]) -> [Self] {
        ModelDownloadStatus.Group.allCases.compactMap { group in
            let rows = entries.filter { $0.1.group == group }
            guard !rows.isEmpty else { return nil }
            let transferring = rows.contains { entry in
                switch entry.1 {
                case .downloading, .verifying: true
                default: false
                }
            }
            return Self(id: group, items: rows.map(\.0), transferring: transferring)
        }
    }
}

extension RussianPackKind {
    var name: String {
        switch self {
        case .grammar: String(localized: "Russian grammar")
        case .punctuation: String(localized: "Russian punctuation")
        }
    }

    var downloadBytes: Int64 {
        switch self {
        case .grammar: RussianGrammarPack.archive.bytes
        case .punctuation: RussianPunctuationInstaller.downloadBytes
        }
    }

    @MainActor
    var transferSize: String { Self.size(downloadBytes) }

    @MainActor
    var expandedSize: String { Self.size(installedBytes) }

    @MainActor
    private static func size(_ bytes: Int64) -> String {
        let wholeMB = (bytes + 500_000) / 1_000_000
        return KeyboardParakeetDownload.wholeMegabytes(wholeMB * 1_000_000)
    }

    var installedBytes: Int64 {
        let files = self == .grammar ? RussianGrammarPack.files : RussianPunctuationPack.files
        return files.values.reduce(0) { $0 + $1.bytes }
    }
}

struct ModelDownloadButton: View {
    let name: String
    let size: String
    let retry: Bool
    let confirm: () -> Void

    var body: some View {
        Button(action: confirm) {
            Label {
                if retry {
                    Text("Try again")
                } else {
                    Text("Download \(size)")
                }
            } icon: {
                Image(systemName: "arrow.down.circle")
            }
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .accessibilityLabel(Text("Download \(name), \(size)"))
        .accessibilityHint("Choose Wi-Fi or mobile data.")
    }
}

struct ModelTransferProgress: View {
    let name: String
    let bytes: Int64
    let status: ModelDownloadStatus
    let cancelIdentifier: String
    let cancel: () -> Void

    static func reading(fraction: Double, bytes: Int64) -> String {
        let amount = KeyboardParakeetDownload.format(Int64((Double(bytes) * fraction).rounded()))
        let total = KeyboardParakeetDownload.format(bytes)
        let percent = fraction < 0.01 ? "<" + 0.01.formatted(.percent)
            : min(fraction, 0.99).formatted(.percent.precision(.fractionLength(0)))
        return String(localized: "\(amount) of \(total)") + " · " + percent
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            if case let .downloading(fraction) = status, fraction > 0 {
                ProgressView(value: fraction)
                    .accessibilityLabel(Text(name))
                    .accessibilityValue(Text(verbatim: Self.reading(fraction: fraction, bytes: bytes)))
            }
            SettingsAdaptiveRow {
                if case let .downloading(fraction) = status, fraction > 0 {
                    Text(verbatim: Self.reading(fraction: fraction, bytes: bytes))
                        .font(.subheadline)
                        .monospacedDigit()
                        .accessibilityHidden(true)
                } else {
                    Label {
                        if status == .downloading(0) {
                            Text("Connecting…")
                        } else {
                            Text("Verifying \(name)…")
                        }
                    } icon: {
                        ProgressView()
                    }
                }
            } control: {
                Button(action: cancel) {
                    Text("Cancel")
                        .frame(minWidth: 44, minHeight: 44)
                        .contentShape(Rectangle())
                }
                .accessibilityLabel(Text("Cancel \(name) download"))
                .accessibilityIdentifier(cancelIdentifier)
            }
        }
    }
}
