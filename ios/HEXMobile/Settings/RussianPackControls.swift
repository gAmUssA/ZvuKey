import SwiftUI

struct RussianPackControls<Installer: RussianPackInstaller>: View {
    let downloads: RussianPackDownload<Installer>
    @Environment(\.scenePhase) private var scenePhase
    @State private var confirmDownload = false
    @State private var confirmRemoval = false

    private var grammar: Bool { downloads.kind == .grammar }
    private var prefix: String { downloads.kind.rawValue }
    private var downloadTitle: LocalizedStringKey {
        grammar ? "Download Russian grammar?" : "Download Russian punctuation?"
    }
    private var removalTitle: LocalizedStringKey {
        grammar ? "Remove Russian grammar?" : "Remove Russian punctuation?"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            controls
            if let message = downloads.message {
                Text(message)
                    .font(.subheadline)
                    .accessibilityIdentifier(prefix + ".error")
            }
        }
        .onChange(of: scenePhase, initial: true) {
            if scenePhase == .active { downloads.refresh() }
        }
        .confirmationDialog(downloadTitle, isPresented: $confirmDownload, titleVisibility: .visible) {
            Button("Wi-Fi only") { downloads.start(cellular: false) }
            Button("Allow mobile data") { downloads.start(cellular: true) }
            Button("Cancel", role: .cancel) {}
        } message: {
            let kind = downloads.kind
            if grammar {
                Text("\(kind.transferSize) download from GitHub. The installed pack uses \(kind.expandedSize).")
            } else {
                Text("\(kind.transferSize) download from Hugging Face. The installed pack uses \(kind.expandedSize).")
            }
        }
        .confirmationDialog(removalTitle, isPresented: $confirmRemoval, titleVisibility: .visible) {
            Button("Remove", role: .destructive) { downloads.remove() }
            Button("Cancel", role: .cancel) {}
        } message: {
            if grammar {
                Text("Spelling and basic checks will still work.")
            } else {
                Text("Built-in punctuation checks and developer terms will still work.")
            }
        }
    }

    @ViewBuilder private var controls: some View {
        let kind = downloads.kind
        let size = kind.expandedSize
        switch downloads.status {
        case .unavailable:
            SettingsNote(grammar ? "This installation can’t share a grammar pack with the keyboard."
                         : "This installation can’t share settings or models with the keyboard.")
        case .downloading, .verifying:
            ModelTransferProgress(
                name: kind.name, bytes: kind.downloadBytes, status: downloads.status,
                cancelIdentifier: prefix + ".cancel", cancel: downloads.cancel
            )
        case .installed, .incomplete:
            if downloads.installed {
                Label("Installed · \(size)", systemImage: "checkmark.circle.fill")
                    .foregroundStyle(HexTheme.success)
            } else {
                SettingsNote("This pack is incomplete. Remove it and download it again.")
            }
            Button(role: .destructive) {
                confirmRemoval = true
            } label: {
                Text("Remove").foregroundStyle(HexTheme.danger).frame(minHeight: 44)
            }
            .accessibilityLabel(Text("Remove “\(kind.name)”"))
            .accessibilityIdentifier(prefix + ".remove")
        case .available, .failed:
            let transfer = kind.transferSize
            SettingsAdaptiveRow {
                Text("Uses \(size) after installation")
                    .font(.subheadline)
                    .foregroundStyle(HexTheme.textMuted)
            } control: {
                ModelDownloadButton(name: kind.name, size: transfer, retry: downloads.status == .failed) {
                    confirmDownload = true
                }
                .accessibilityIdentifier(prefix + ".download")
            }
        }
    }
}
