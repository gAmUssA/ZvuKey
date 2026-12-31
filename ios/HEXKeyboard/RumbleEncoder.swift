import CoreML
import Foundation
#if ZVUKEY_RUMBLE_TESTS
    @testable import HEX
#endif
import KeyboardTranscribe

nonisolated enum RumbleEncoder {
    static func encode(
        _ samples: [Float], pack: RumblePack, require: (Int) throws -> Void,
        predict: (MLModel, MLDictionaryFeatureProvider) throws -> any MLFeatureProvider = {
            try $0.prediction(from: $1)
        }
    ) throws -> [Float] {
        let frames = samples.count / 160
        guard frames > 0, frames <= 800 else { throw RumbleError.duration }
        let features = try mel(samples, frames: frames, file: pack.filters)
        let count = RumbleAudio.tokens(for: frames)
        let provider = try input(features, frames: frames, count: count)
        let config = MLModelConfiguration()
        config.computeUnits = .cpuAndNeuralEngine
        try require(RumbleBudget.load)
        let encoder = try MLModel(contentsOf: pack.encoder, configuration: config)
        try require(RumbleBudget.reserve)
        let prediction = try predict(encoder, provider)
        try require(RumbleBudget.reserve)
        return try embeddings(prediction, count: count)
    }

    private static func input(_ features: [Float], frames: Int, count: Int) throws -> MLDictionaryFeatureProvider {
        let input = try MLMultiArray(shape: [1, 128, 800], dataType: .float16)
        try input.withUnsafeMutableBufferPointer(ofType: Float16.self) { values, strides in
            guard strides.count == 3, 127 * strides[1] + 799 * strides[2] < values.count else {
                throw RumbleError.decode
            }
            for row in 0..<128 {
                for index in 0..<800 {
                    let value = index < frames ? features[row * frames + index] : 0
                    values[strides[1] * row + strides[2] * index] = Float16(value)
                }
            }
        }
        let mask = try MLMultiArray(shape: [1, 1, 1, 104], dataType: .float16)
        try mask.withUnsafeMutableBufferPointer(ofType: Float16.self) { values, strides in
            guard strides.count == 4, 103 * strides[3] < values.count else { throw RumbleError.decode }
            for index in 0..<104 { values[index * strides[3]] = index < count ? 0 : -10_000 }
        }
        return try MLDictionaryFeatureProvider(dictionary: ["mel": input, "mask": mask])
    }

    private static func embeddings(_ prediction: any MLFeatureProvider, count: Int) throws -> [Float] {
        guard let output = prediction.featureValue(for: "audio")?.multiArrayValue,
            output.dataType == .float16, output.shape == [1, 104, 1024]
        else { throw RumbleError.decode }
        let row = output.strides[1].intValue
        let col = output.strides[2].intValue
        return try output.withUnsafeBufferPointer(ofType: Float16.self) { values in
            guard row > 0, col > 0, 103 * row + 1023 * col < values.count else { throw RumbleError.decode }
            var embeddings = [Float]()
            embeddings.reserveCapacity(count * 1024)
            for step in 0..<count {
                for index in 0..<1024 {
                    let item = values[step * row + index * col]
                    guard item.isFinite else { throw RumbleError.decode }
                    embeddings.append(Float(item))
                }
            }
            return embeddings
        }
    }

    private static func mel(_ samples: [Float], frames: Int, file: URL) throws -> [Float] {
        let filters = try Data(contentsOf: file)
        guard filters.count == RumblePack.filtersPin.bytes else { throw RumbleError.integrity }
        var output = [Float](repeating: 0, count: 128 * frames)
        let length = output.count
        let success = filters.withUnsafeBytes { bytes in
            let values = bytes.bindMemory(to: Float.self)
            return zk_rumble_mel(
                samples, Int32(samples.count), values.baseAddress?.advanced(by: 4), values.count - 4, &output, length
            )
        }
        guard success, output.allSatisfy(\.isFinite) else { throw RumbleError.decode }
        return output
    }
}
