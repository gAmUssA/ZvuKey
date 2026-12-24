import FluidAudio
import Foundation

/// The app and the offline comparison use the same file reader and decoder settings.
/// The transcriber still owns model selection, download, memory checks and recovery.
nonisolated struct ParakeetFileDecoder {
    private let manager: AsrManager

    init(models: AsrModels) async throws {
        let manager = AsrManager(config: .default)
        try await manager.loadModels(models)
        self.manager = manager
    }

    func transcribe(_ audioURL: URL) async throws -> String {
        let layers = await manager.decoderLayerCount
        var state = TdtDecoderState.make(decoderLayers: layers)
        let result = try await manager.transcribe(audioURL, decoderState: &state)
        let text = result.text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { throw ParakeetTranscriber.TranscriberError.emptyTranscript }
        return text
    }
}
