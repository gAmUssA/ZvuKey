import CoreML
import FluidAudio
import Foundation
@testable import HEX
import Testing

extension DictationComparisonTests {
    enum Parakeet: String, CaseIterable {
        case appStandard = "app-v2"
        case appSmall = "app-110m"
        case appSmallCPU = "app-110m-cpu"
        case standard = "parakeet-v2"
        case small = "parakeet-110m"
        case smallCPU = "parakeet-110m-cpu"
        case redux = "parakeet-redux"
        case reduxEnglish = "parakeet-redux-english"
        case ultra
        case ultraEnglish = "ultra-english"

        var version: AsrModelVersion {
            switch self {
            case .appStandard, .standard: .v2
            case .appSmall, .appSmallCPU, .small, .smallCPU: .tdtCtc110m
            case .redux, .reduxEnglish: .redux
            case .ultra, .ultraEnglish: .ultra
            }
        }

        var usesAppDecoder: Bool { self == .appStandard || self == .appSmall || self == .appSmallCPU }
        var cpuOnly: Bool { self == .smallCPU || self == .appSmallCPU }
        var englishHint: Bool { self == .reduxEnglish || self == .ultraEnglish }
        var english: Bool { version == .v2 || version == .tdtCtc110m || englishHint }

        var configuration: MLModelConfiguration {
            let config = AsrModels.defaultConfiguration()
            if version == .tdtCtc110m {
                config.computeUnits = cpuOnly ? .cpuOnly : .cpuAndNeuralEngine
            }
            return config
        }
    }

    static func recognizer(
        _ name: String, folder: URL, guardName: String
    ) async throws -> (URL) async throws -> String {
        if let parakeet = Parakeet(rawValue: name) {
            if parakeet.version == .ultra { try #require(ParakeetUltraModel.isDownloaded(in: folder)) }
            let models = try AsrModels.loadLocal(
                from: folder, version: parakeet.version, configuration: parakeet.configuration
            )
            if parakeet.usesAppDecoder {
                let decoder = try await ParakeetFileDecoder(models: models)
                return { url in
                    do {
                        return try await decoder.transcribe(url)
                    } catch ParakeetTranscriber.TranscriberError.emptyTranscript {
                        return ""
                    }
                }
            }
            let manager = AsrManager(config: ASRConfig(
                parallelChunkConcurrency: 1, streamingThreshold: ASRConstants.maxModelSamples
            ))
            try await manager.loadModels(models)
            let layers = await manager.decoderLayerCount
            return { url in
                var state = TdtDecoderState.make(decoderLayers: layers)
                return try await manager.transcribe(
                    url, decoderState: &state, language: parakeet.englishHint ? .english : nil
                ).text
            }
        }
        let files = GigaAMFiles(directory: folder)
        if name == "keyboard-dev" {
            let keyboard = KeyboardGigaAM(guardName: guardName, copyID: { "fixture" })
            return { try await keyboard.transcribe($0, files: files) }
        }
        let model = try #require(GigaAMModel(rawValue: name))
        let host = GigaAMTranscriber(choice: .init(model: model, language: "ru-RU"), files: files)
        try await host.prepare { _ in }
        return { try await host.transcribe($0) }
    }
}
