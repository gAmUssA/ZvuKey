import Foundation

/// Stable result IDs for the App Group. A missing or newer ID leaves the transcript usable.
nonisolated enum DictationRecognizer: String, CaseIterable, Codable, Sendable {
    case appleSpeech
    case parakeetV2
    case parakeetUltra
    case compactUltra
    case cohereNano
    case gigaAM
    case gigaAMDev
    case tinyASRLite
    case rumble2Flash

    var name: String {
        switch self {
        case .appleSpeech: "Apple Speech"
        case .parakeetV2: "Parakeet V2"
        case .parakeetUltra: "Parakeet Ultra"
        case .compactUltra: "Compact Ultra"
        case .cohereNano: "Cohere Nano"
        case .gigaAM: GigaAMModel.multilingual.name
        case .gigaAMDev: GigaAMModel.developer.name
        case .tinyASRLite: "TinyASR Lite"
        case .rumble2Flash: "Rumble 2 Flash"
        }
    }
}

/// Only a finished local decode identifies a recognizer. A relay attempt can still end locally.
nonisolated struct DictationSource: Equatable, Sendable {
    let status: AstraStatus?
    let recognizer: DictationRecognizer?
    let relayName: String?

    init(status: AstraStatus? = nil, recognizer: DictationRecognizer? = nil, relayName: String? = nil) {
        self.status = status
        self.recognizer = status == .astra ? nil : recognizer
        if status == .astra, let relayName, AstraProvider.acceptsName(relayName) {
            self.relayName = relayName
        } else {
            self.relayName = nil
        }
    }

    var isEmpty: Bool { status == nil && recognizer == nil }

    @MainActor static func active(_ status: AstraStatus?) -> Self {
        Self(status: status, relayName: status == .astra ? AstraDictation().provider.engineName : nil)
    }

    @MainActor var label: String? {
        // The provider can change while a result waits for insertion.
        if status == .astra {
            guard let relayName else { return String(localized: "Transcribed by the relay") }
            return String(localized: "Transcribed by \(relayName)")
        }
        guard let recognizer else { return status?.label }
        let name = String(localized: "Recognized on this iPhone with \(recognizer.name).")
        return status.map { "\(name) \($0.label)" } ?? name
    }
}

/// The speech engine Hex dictates with. Display copy lives in `displayName`; every decision
/// switches on the enum instead of comparing display strings.
nonisolated enum DictationEngine: Equatable, Sendable {
    /// Launch hasn't resolved the engine yet.
    case undecided
    /// iOS 26+ `SpeechAnalyzer` (`SpeechTranscriber` or `DictationTranscriber`).
    case appleSpeech
    /// Pre-iOS 26 on-device `SFSpeechRecognizer` (model managed by iOS, never downloaded by Hex).
    case onDeviceRecognizer
    /// FluidAudio Parakeet V2 (English).
    case parakeetV2
    /// FluidAudio Parakeet Ultra (multilingual).
    case parakeetUltra
    /// Opt-in Labs 14-language Core ML model (35 s int8_pc, auto-LID).
    case cohereNano
    case gigaAM(GigaAMModel)

    var recognizer: DictationRecognizer? {
        switch self {
        case .undecided: nil
        case .appleSpeech, .onDeviceRecognizer: .appleSpeech
        case .parakeetV2: .parakeetV2
        case .parakeetUltra: .parakeetUltra
        case .cohereNano: .cohereNano
        case .gigaAM(.multilingual): .gigaAM
        case .gigaAM(.developer): .gigaAMDev
        }
    }

    var displayName: String { recognizer?.name ?? "Local speech" }

    var isGigaAM: Bool {
        if case .gigaAM = self { return true }
        return false
    }

    var isAppleSpeech: Bool {
        self == .appleSpeech || self == .onDeviceRecognizer
    }

    /// Whether getting this engine ready downloads a model in Hex (not `SFSpeechRecognizer`,
    /// whose model iOS keeps).
    var downloads: Bool {
        self != .onDeviceRecognizer && !isGigaAM
    }

    /// Whether the keyboard's own speech preparation simply follows Hex's app engine: Apple
    /// Speech shares the same on-device model unless the keyboard can't get it
    /// (`keyboardNeedsHex`). With Parakeet in Hex the keyboard still needs Apple's model, which
    /// it dictates with until it has Parakeet loaded itself (the multilingual model's languages
    /// too: they never go to Hex).
    func keyboardSpeechFollowsApp(keyboardNeedsHex: Bool) -> Bool {
        switch self {
        case .gigaAM: true
        case .appleSpeech, .onDeviceRecognizer:
            !keyboardNeedsHex
        case .undecided, .parakeetV2, .parakeetUltra, .cohereNano:
            false
        }
    }
}
