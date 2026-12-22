import SwiftUI

struct RussianPackControls<Installer: RussianPackInstaller>: View {
    let downloads: RussianPackDownload<Installer>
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
        .onAppear { downloads.refresh() }
        .confirmationDialog(downloadTitle, isPresented: $confirmDownload, titleVisibility: .visible) {
            Button("Wi-Fi only") { downloads.start(cellular: false) }
            Button("Allow mobile data") { downloads.start(cellular: true) }
            Button("Cancel", role: .cancel) {}
        } message: {
            if grammar {
                Text("102 MB download from GitHub. The installed pack uses 160 MB.")
            } else {
                Text("30 MB download from Hugging Face. The installed pack uses 31 MB.")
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
        if !downloads.available {
            info(grammar ? "This installation can’t share a grammar pack with the keyboard."
                         : "This installation can’t share settings or models with the keyboard.")
        } else if let progress = downloads.progress {
            ProgressView(value: progress)
                .accessibilityLabel(grammar ? "Russian grammar" : "Russian punctuation")
            HStack {
                if progress == 1 {
                    Text(grammar ? "Verifying grammar pack…" : "Verifying punctuation pack…")
                } else {
                    Text(progress, format: .percent.precision(.fractionLength(0)))
                }
                Spacer(minLength: 8)
                Button("Cancel", action: downloads.cancel).frame(minHeight: 44)
            }
        } else if downloads.hasFiles {
            if downloads.installed {
                Label(grammar ? "Installed · 160 MB" : "Installed · 31 MB", systemImage: "checkmark.circle.fill")
                    .foregroundStyle(HexTheme.success)
            } else {
                info("This pack is incomplete. Remove it and download it again.")
            }
            Button(role: .destructive) {
                confirmRemoval = true
            } label: {
                Text("Remove").foregroundStyle(HexTheme.danger).frame(minHeight: 44)
            }
            .accessibilityIdentifier(prefix + ".remove")
        } else {
            Button {
                confirmDownload = true
            } label: {
                Text(grammar ? "Download · 102 MB" : "Download · 30 MB").foregroundStyle(HexTheme.textContrast)
            }
            .buttonStyle(.borderedProminent)
            .tint(HexTheme.bgContrast)
            .controlSize(.large)
            .accessibilityIdentifier(prefix + ".download")
        }
    }

    private func info(_ text: LocalizedStringKey) -> some View {
        Text(text).font(.subheadline).foregroundStyle(HexTheme.textMuted).fixedSize(horizontal: false, vertical: true)
    }
}
