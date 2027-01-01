import SwiftUI

/// Only the app installs optional speech packs. Keep this preference separate from automatic transfers.
@MainActor @Observable
final class SpeechPackNetwork {
    static let shared = SpeechPackNetwork(defaults: .standard)
    static let key = "settings.optionalSpeechPacks.allowCellular"

    enum Choice: Equatable {
        case wifiOnly, mobileOnce, saved
    }

    private let defaults: UserDefaults
    var allowsCellular: Bool {
        didSet { defaults.set(allowsCellular, forKey: Self.key) }
    }

    init(defaults: UserDefaults) {
        self.defaults = defaults
        allowsCellular = defaults.object(forKey: Self.key) as? Bool ?? false
    }

    var primary: Choice { allowsCellular ? .saved : .wifiOnly }
    var alternative: Choice { allowsCellular ? .wifiOnly : .mobileOnce }

    func permitsCellular(_ choice: Choice) -> Bool {
        switch choice {
        case .wifiOnly: false
        case .mobileOnce: true
        case .saved: allowsCellular
        }
    }
}

struct SpeechPackNetworkRow: View {
    @Bindable var network = SpeechPackNetwork.shared

    var body: some View {
        SettingsToggleRow(
            title: String(localized: "Allow cellular downloads"),
            detail: String(localized: """
            For new GigaAM, TinyASR Lite, Rumble and Compact Ultra downloads. Data charges may apply.
            """),
            isOn: $network.allowsCellular,
            allowsLabelTap: true
        )
        .accessibilityIdentifier("model-downloads.allow-cellular")
    }
}

struct SpeechPackDownloadButtons: View {
    let name: String
    let size: String
    let identifier: String
    let retry: Bool
    let start: (Bool) -> Void
    var network = SpeechPackNetwork.shared

    var body: some View {
        let primary = network.primary
        let alternative = network.alternative
        VStack(spacing: 2) {
            Button { start(network.permitsCellular(primary)) } label: {
                primaryLabel(wifiOnly: primary == .wifiOnly)
                    .foregroundStyle(HexTheme.textContrast)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, minHeight: 24)
            }
            .buttonStyle(.borderedProminent)
            .tint(HexTheme.bgContrast)
            .controlSize(.large)
            .accessibilityIdentifier(identifier + ".download")
            .accessibilityValue(Text(verbatim: name))
            .accessibilityHint(primary == .wifiOnly ? Text("Wi-Fi only") : Text("Wi-Fi or mobile data"))

            Button { start(network.permitsCellular(alternative)) } label: {
                Label {
                    if alternative == .mobileOnce {
                        Text("Use mobile data once")
                    } else {
                        Text("Wi-Fi only")
                    }
                } icon: {
                    Image(systemName: alternative == .mobileOnce ? "antenna.radiowaves.left.and.right" : "wifi")
                }
                .font(.subheadline.weight(.medium))
                .foregroundStyle(HexTheme.agentBlue)
                .fixedSize(horizontal: false, vertical: true)
                .frame(minHeight: 44)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier(identifier + (alternative == .mobileOnce ? ".cellular" : ".wifi"))
            .accessibilityValue(Text("\(name) · \(size)"))
        }
    }

    @ViewBuilder
    private func primaryLabel(wifiOnly: Bool) -> some View {
        switch (retry, wifiOnly) {
        case (false, true): Text("Download on Wi-Fi (\(size))")
        case (true, true): Text("Retry on Wi-Fi (\(size))")
        case (false, false): Text("Download \(size)")
        case (true, false): Text("Try again (\(size))")
        }
    }
}
