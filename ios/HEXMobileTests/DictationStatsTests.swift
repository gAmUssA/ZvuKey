import Foundation
@testable import HEX
import Testing

struct DictationStatsTests {
    @Test(arguments: [
        (DictationEngine.appleSpeech, "SpeechAnalyzer", "Apple Speech"),
        (.onDeviceRecognizer, "SFSpeechRecognizer", "Apple Speech"),
        (.parakeetV2, "FluidAudio", "Parakeet V2"),
        (.parakeetUltra, "FluidAudio", "Parakeet Ultra"),
        (.cohereNano, "Core ML", "Cohere Nano"),
        (.gigaAM(.developer), "transcribe.cpp", "GigaAM Dev"),
        (.gigaAM(.multilingual), "transcribe.cpp", "GigaAM Multilingual v2")
    ])
    func localEngine(_ engine: DictationEngine, runtime: String, model: String) {
        let stats = DictationStats(
            engine: engine, language: "ru-RU", seconds: 6.7, latency: .milliseconds(219)
        )
        #expect(stats.engineName == runtime)
        #expect(stats.modelName == model)
        #expect(stats.language == "ru-RU")
        #expect(stats.seconds == 6.7)
        #expect(stats.milliseconds == 219)
    }

    @Test func relayDoesNotClaimALocalModel() {
        let stats = DictationStats(
            engine: .parakeetUltra, language: "en-US", seconds: 11.8, latency: .microseconds(311_750),
            source: DictationSource(status: .astra, relayName: "Test provider")
        )
        #expect(stats.modelName == nil)
        #expect(stats.engineName == "Test provider")
        #expect(stats.milliseconds == 312)
    }

    @Test func fallbackNamesTheRecognizerThatFinished() {
        let stats = DictationStats(
            engine: .gigaAM(.developer), language: "en-US", seconds: 6.8, latency: .milliseconds(3304),
            source: DictationSource(status: .onDevice, recognizer: .gigaAMDev, relayName: "Test provider")
        )
        #expect(stats.modelName == "GigaAM Dev")
        #expect(stats.engineName == "transcribe.cpp")
        #expect(stats.milliseconds == 3304)
    }
}
