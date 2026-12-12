import SwiftUI

/// Opening this sheet is the only time we request the provider list.
/// Choosing a different entry never turns remote dictation on.
struct DictationProviderPicker: View {
    let current: AstraProvider?
    let onSelect: (AstraProvider) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var providers: [AstraProvider]?
    @State private var unavailable = false
    @State private var olderRelay = false
    @State private var refresh = 0
    @State private var pending: AstraProvider?

    var body: some View {
        NavigationStack {
            List {
                Section {
                    if let providers {
                        ForEach(providers) { provider in
                            Button {
                                if provider == current { dismiss() }
                                else if AstraDictation().isEnabled { pending = provider }
                                else { select(provider) }
                            } label: {
                                HStack {
                                    VStack(alignment: .leading, spacing: 3) {
                                        Text(verbatim: provider.name)
                                        if !provider.context {
                                            Text("Audio only · No work context")
                                                .font(.footnote)
                                                .foregroundStyle(.secondary)
                                        }
                                    }
                                    Spacer()
                                    if current == provider {
                                        Image(systemName: "checkmark").accessibilityLabel("Selected")
                                    }
                                }
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                        }
                    } else if unavailable {
                        Text("Can’t load providers. Check Tailscale, Incognito and access to your relay.")
                        Button("Try again") {
                            unavailable = false
                            refresh += 1
                        }
                    } else {
                        ProgressView("Checking your relay…")
                    }
                } footer: {
                    if olderRelay {
                        Text("This relay has no provider list. It supports the original Astra setup.")
                    } else if let current, let providers, !providers.contains(current) {
                        Text("The saved provider is unavailable. Choose a provider and turn dictation on again in Labs.")
                    } else {
                        Text("Your relay lists the providers you configured. Checking this list sends no audio. Choose a provider, then enable dictation in Labs.")
                    }
                }
            }
            .navigationTitle("Provider")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
            }
            .task(id: refresh) {
                do {
                    providers = try await AstraDictation().availableProviders()
                } catch let error as AstraHTTPError where error.status == 404 {
                    olderRelay = true
                    providers = [.legacy]
                } catch {
                    if !Task.isCancelled { unavailable = true }
                }
            }
            .alert("Switch provider?", isPresented: Binding(
                get: { pending != nil },
                set: { if !$0 { pending = nil } }
            ), presenting: pending) { provider in
                Button("Switch provider") { select(provider) }
                Button("Cancel", role: .cancel) {}
            } message: { provider in
                Text("Switching to \(provider.name) turns off remote dictation, Work context and streaming. It clears recent diagnostics on this iPhone. Confirm the new provider in Labs before dictating.")
            }
        }
        .preferredColorScheme(.dark)
    }

    private func select(_ provider: AstraProvider) {
        onSelect(provider)
        dismiss()
    }
}
