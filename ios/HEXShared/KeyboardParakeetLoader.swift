#if ZVUKEY_KEYBOARD || DEBUG
import CoreML
import FluidAudio
import Foundation

/// The app's debug test host exercises the same model loading and window selection as the extension.
nonisolated enum KeyboardParakeetLoader {
    /// Keyboard extensions cannot rely on GPU access. Load off the main thread and decode one window at a time.
    static func load(directory: URL, multilingual: Bool, compactEncoder: URL?) async throws -> AsrManager {
        try Task.checkCancellation()
        let models = try loadModels(directory: directory, multilingual: multilingual, compactEncoder: compactEncoder)
        try Task.checkCancellation()
        let manager = AsrManager(
            config: ASRConfig(
                parallelChunkConcurrency: 1,
                streamingThreshold: ASRConstants.maxModelSamples
            )
        )
        try await manager.loadModels(models)
        return manager
    }

    /// A memory warning during encoder compilation must stop the remaining loads.
    private static func loadModels(directory: URL, multilingual: Bool, compactEncoder: URL?) throws -> AsrModels {
        let version: AsrModelVersion = multilingual ? .ultra : .v2
        func model(_ name: String, _ units: MLComputeUnits) throws -> MLModel {
            try Task.checkCancellation()
            let configuration = AsrModels.defaultConfiguration()
            configuration.computeUnits = units
            return try MLModel(contentsOf: directory.appendingPathComponent(name), configuration: configuration)
        }
        let encoder: MLModel
        let preprocessor: MLModel
        if let url = compactEncoder {
            let config = AsrModels.defaultConfiguration()
            config.computeUnits = .cpuAndNeuralEngine
            encoder = try MLModel(contentsOf: url, configuration: config)
            let mel = encoder.modelDescription.inputDescriptionsByName["mel"]?.multiArrayConstraint
            guard mel?.shape.last?.intValue == 501 else {
                throw AsrModelsError.loadingFailed("Unexpected compact encoder shape")
            }
            preprocessor = try model(ModelNames.ASR.preprocessorFile, .cpuOnly)
        } else {
            preprocessor = try model(ModelNames.ASR.preprocessorFile, .cpuOnly)
            encoder = try model(ModelNames.ASR.encoderFile, .cpuAndNeuralEngine)
        }
        let decoder = try model(ModelNames.ASR.decoderFile, .cpuAndNeuralEngine)
        let joint = try model(multilingual ? ModelNames.ASR.jointV3File : ModelNames.ASR.jointFile, .cpuAndNeuralEngine)
        let data = try Data(contentsOf: directory.appendingPathComponent(ModelNames.ASR.vocabularyFile))
        var vocabulary: [Int: String] = [:]
        for (key, token) in try (JSONSerialization.jsonObject(with: data) as? [String: String]) ?? [:] {
            if let id = Int(key) { vocabulary[id] = token }
        }
        guard (0 ..< version.blankId).allSatisfy({ vocabulary[$0] != nil }) else {
            throw AsrModelsError.loadingFailed("Local vocabulary must contain every token before the blank ID")
        }
        let configuration = AsrModels.defaultConfiguration()
        return AsrModels(
            encoder: encoder,
            preprocessor: preprocessor,
            decoder: decoder,
            joint: joint,
            configuration: configuration,
            vocabulary: vocabulary,
            version: version
        )
    }

    static func transcribe(
        _ manager: AsrManager, file: URL, seconds: Double, compact: Bool
    ) async throws -> ASRResult {
        try Task.checkCancellation()
        let layers = await manager.decoderLayerCount
        var state = TdtDecoderState.make(decoderLayers: layers)
        let result: ASRResult = if compact, CompactUltraBudget.needsWindows(seconds) {
            try await manager.transcribeDiskBacked(file, decoderState: &state)
        } else {
            try await manager.transcribe(file, decoderState: &state)
        }
        if compact { await manager.reset() }
        return result
    }
}
#endif
