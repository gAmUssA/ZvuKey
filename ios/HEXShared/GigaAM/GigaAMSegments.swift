import Accelerate
import Foundation

/// Keep short utterances together. On long recordings a new session at a real pause
/// avoids losing repeated speech across the decoder's 25-second windows.
nonisolated enum GigaAMSegments {
    static let sampleRate = 16_000
    static let window = 25 * sampleRate
    private static let frame = sampleRate / 100

    /// Check only a failed single-window decode, while its PCM is in memory.
    /// Ten active 20 ms frames in a second exclude a tap. Require variation above the floor.
    static func emptyResult(in samples: ArraySlice<Float>) -> GigaAMError {
        let minimum = Int(EmptyCapture.minimumDuration * Double(sampleRate))
        guard (minimum...window).contains(samples.count) else { return .noSpeech }
        let step = sampleRate / 50
        var levels = [Float]()
        for start in stride(from: samples.startIndex, through: samples.endIndex - step, by: step) {
            let rms = vDSP.rootMeanSquare(samples[start..<(start + step)])
            guard rms.isFinite else { return .decode }
            levels.append(rms)
        }
        guard let peak = levels.max(), peak >= 0.003, let floor = levels.min(), floor < 0.5 * peak else {
            return .noSpeech
        }
        let threshold = max(0.003, 2 * floor)
        var active = 0
        for (index, rms) in levels.enumerated() {
            if rms >= threshold { active += 1 }
            if index >= 50, levels[index - 50] >= threshold { active -= 1 }
            if active >= 10 { return .audibleEmpty }
        }
        return .noSpeech
    }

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
