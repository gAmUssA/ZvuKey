import Foundation

struct DictationResult {
    let text: String
    let stats: DictationStats
    var beforeFormatting: String?
}

/// The language is the setting at capture time. A multilingual model may hear other languages.
nonisolated struct DictationStats: Equatable {
    let engineName: String?
    let modelName: String?
    let language: String
    let seconds: TimeInterval
    let milliseconds: Int

    var durationLabel: String {
        let value = seconds.formatted(.number.precision(.fractionLength(1)))
        return String(localized: "\(value) s")
    }

    init(
        engine: DictationEngine, language: String, seconds: TimeInterval, latency: Duration,
        source: DictationSource = DictationSource()
    ) {
        self.language = language
        self.seconds = seconds
        milliseconds = max(0, Int((latency / .milliseconds(1)).rounded()))
        if source.status == .astra {
            engineName = source.relayName
            modelName = nil
        } else {
            engineName = engine.runtimeName
            modelName = engine.recognizer?.name
        }
    }
}

private extension DictationEngine {
    nonisolated var runtimeName: String? {
        switch self {
        case .undecided: nil
        case .appleSpeech: "SpeechAnalyzer"
        case .onDeviceRecognizer: "SFSpeechRecognizer"
        case .parakeetV2, .parakeetUltra: "FluidAudio"
        case .cohereNano: "Core ML"
        case .gigaAM: "transcribe.cpp"
        }
    }
}
