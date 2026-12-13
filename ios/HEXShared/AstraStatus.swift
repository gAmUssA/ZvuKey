import Foundation

/// The checked cloud is reserved for a usable response. A network attempt can
/// still finish locally, even after the relay has received the entire recording.
nonisolated enum AstraStatus: String, Codable, Sendable, CaseIterable {
    case afterStop, streaming, phrases, sending, astra
    case onDevice, incognito, protectedField, fieldChanged, interrupted
    case unavailable, offline, timedOut, denied, busy, tooLong, tooShort, invalidAudio

    var canUpload: Bool { self == .afterStop || self == .streaming || self == .phrases }

    var symbol: String {
        switch self {
        case .afterStop: "icloud"
        case .streaming: "icloud.and.arrow.up"
        case .phrases: "icloud.and.arrow.up.fill"
        case .sending: "icloud.fill"
        case .astra: "checkmark.icloud.fill"
        case .unavailable, .offline, .timedOut, .denied, .busy: "icloud.slash"
        default: "iphone"
        }
    }

    @MainActor var label: String { label(for: AstraDictation().provider) }

    func label(for provider: AstraProvider) -> String {
        switch self {
        case .afterStop: String(localized: "\(provider.engineName) on stop")
        case .streaming: String(localized: "Streaming to relay")
        case .phrases: String(localized: "Streaming for phrase transcription")
        case .sending: String(localized: "Waiting for \(provider.engineName)")
        case .astra: String(localized: "Transcribed by \(provider.engineName)")
        case .onDevice: String(localized: "Upload permission unconfirmed · On-device")
        case .incognito: String(localized: "Incognito · On-device")
        case .protectedField: String(localized: "Protected field · On-device")
        case .fieldChanged: String(localized: "Field changed · On-device")
        case .interrupted: String(localized: "Upload interrupted · On-device")
        case .unavailable: String(localized: "\(provider.engineName) unavailable · On-device")
        case .offline: String(localized: "Can’t reach relay · Check Tailscale")
        case .timedOut: String(localized: "Relay timed out · On-device")
        case .denied: String(localized: "Relay denied access · On-device")
        case .busy: String(localized: "Relay busy · On-device")
        case .tooLong: String(localized: "Over the recording limit · On-device")
        case .tooShort: String(localized: "Under 0.3s · On-device")
        case .invalidAudio: String(localized: "Incompatible audio · On-device")
        }
    }

    static func fallback(for error: Error) -> Self {
        if let error = error as? AstraHTTPError {
            switch error.status {
            case 401, 403: return .denied
            case 429: return .busy
            case 408, 504: return .timedOut
            default: return .unavailable
            }
        }
        switch (error as? URLError)?.code {
        case .notConnectedToInternet, .cannotFindHost, .dnsLookupFailed,
             .cannotConnectToHost, .networkConnectionLost: return .offline
        case .timedOut: return .timedOut
        default: return .unavailable
        }
    }
}

nonisolated struct AstraHTTPError: Error {
    let status: Int
}

/// Presentation only. Neither provider names nor error descriptions belong in a report.
nonisolated enum AstraReadiness: Error, Equatable {
    case ready, incognito, providerChanged, offline, denied, busy, timedOut, unavailable
    case missingStreaming, missingPhrases, missingProfile

    init(error: Error) {
        if let reason = error as? Self { self = reason }
        else if (error as? AstraHTTPError)?.status == 409 { self = .providerChanged }
        else { self = Self(fallback: .fallback(for: error)) }
    }

    init(fallback: AstraStatus) {
        switch fallback {
        case .offline: self = .offline
        case .denied: self = .denied
        case .busy: self = .busy
        case .timedOut: self = .timedOut
        case .incognito: self = .incognito
        default: self = .unavailable
        }
    }

    var message: String {
        switch self {
        case .ready: String(localized: "Relay ready")
        case .incognito: String(localized: "Incognito keeps dictation on this iPhone. Turn it off to check the relay.")
        case .providerChanged: String(localized: "The provider changed. Choose a provider in Labs and turn dictation on again.")
        case .offline: String(localized: "Can’t reach the relay. Check Tailscale and your connection.")
        case .denied: String(localized: "Access denied. Check that your relay allows this iPhone.")
        case .busy: String(localized: "Relay busy. Wait a moment and try again.")
        case .timedOut: String(localized: "Relay timed out. Check your connection and try again.")
        case .unavailable: String(localized: "Check your relay and provider settings, then try again.")
        case .missingStreaming: String(localized: "Update your relay to stream audio. You can still send recordings after stop.")
        case .missingPhrases: String(localized: "Update your relay to transcribe during pauses. Streaming still works.")
        case .missingProfile: String(localized: "Check the work profile on your relay. Dictation still works without it.")
        }
    }
}
