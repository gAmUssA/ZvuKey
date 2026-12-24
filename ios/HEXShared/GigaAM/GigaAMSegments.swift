import Accelerate
import Foundation

/// Keep short utterances together. On long recordings a new session at a real pause
/// avoids losing repeated speech across the decoder's 25-second windows.
nonisolated enum GigaAMSegments {
    static let sampleRate = 16_000
    static let window = 25 * sampleRate
    private static let frame = sampleRate / 100

    static func ranges(in samples: [Float]) throws -> [Range<Int>] {
        try ranges(sampleCount: samples.count) { samples[$0] }
    }

    /// Each read starts on a 10 ms boundary. Only the final frame can be short.
    static func ranges(sampleCount: Int, read: (Range<Int>) throws -> ArraySlice<Float>) throws -> [Range<Int>] {
        guard sampleCount >= Int(EmptyCapture.minimumDuration * Double(sampleRate)) else {
            throw GigaAMError.noSpeech
        }
        var levels = [Float]()
        for first in stride(from: 0, to: sampleCount, by: sampleRate) {
            try Task.checkCancellation()
            let span = first..<min(first + sampleRate, sampleCount)
            let samples = try read(span)
            guard samples.count == span.count else { throw GigaAMError.decode }
            for index in stride(from: samples.startIndex, to: samples.endIndex, by: frame) {
                let end = min(index + frame, samples.endIndex)
                let rms = vDSP.rootMeanSquare(samples[index..<end])
                guard rms.isFinite else { throw GigaAMError.decode }
                levels.append(rms)
            }
        }
        guard levels.contains(where: { $0 > 0.0001 }) else { throw GigaAMError.noSpeech }
        guard sampleCount > window else { return [0..<sampleCount] }

        let spans = split(levels[...], threshold: 0.0001, pause: 25)
        let frames = spans.flatMap { span in
            span.count * frame > window ? split(levels[span], threshold: 0.001, pause: 40) : [span]
        }
        return frames.map {
            ($0.lowerBound * frame)..<min(sampleCount, $0.upperBound * frame)
        }
    }

    private static func split(_ levels: ArraySlice<Float>, threshold: Float, pause: Int) -> [Range<Int>] {
        var remaining = levels.count { $0 > threshold }
        var start = levels.startIndex
        var silent = 0
        var spoken = 0
        var result: [Range<Int>] = []
        for index in levels.indices {
            guard levels[index] > threshold else {
                silent += 1
                continue
            }
            let middle = index - silent / 2
            if silent >= pause, spoken >= 30, remaining >= 30,
               middle - start >= 50, levels.endIndex - middle >= 50 {
                result.append(start..<middle)
                start = middle
                spoken = 0
            }
            remaining -= 1
            spoken += 1
            silent = 0
        }
        result.append(start..<levels.endIndex)
        return result
    }
}
