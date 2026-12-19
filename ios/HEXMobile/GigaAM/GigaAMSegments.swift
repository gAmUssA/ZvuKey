import Accelerate
import Foundation

/// Keep short utterances together. On long recordings a new session at a real pause
/// avoids losing repeated speech across the decoder's 25-second windows.
nonisolated enum GigaAMSegments {
    static let sampleRate = 16_000
    static let window = 25 * sampleRate
    private static let frame = sampleRate / 100

    static func ranges(in samples: [Float]) throws -> [Range<Int>] {
        guard samples.count >= Int(EmptyCapture.minimumDuration * Double(sampleRate)) else {
            throw GigaAMError.noSpeech
        }
        var levels = [Float]()
        levels.reserveCapacity(samples.count / frame + 1)
        for first in stride(from: 0, to: samples.count, by: frame) {
            let end = min(first + frame, samples.count)
            let rms = vDSP.rootMeanSquare(samples[first..<end])
            guard rms.isFinite else { throw GigaAMError.decode }
            levels.append(rms)
        }
        guard levels.contains(where: { $0 > 0.0001 }) else { throw GigaAMError.noSpeech }
        guard samples.count > window else { return [samples.indices] }

        let spans = split(levels[...], threshold: 0.0001, pause: 25)
        let frames = spans.flatMap { span in
            span.count * frame > window ? split(levels[span], threshold: 0.001, pause: 40) : [span]
        }
        return frames.map {
            ($0.lowerBound * frame)..<min(samples.count, $0.upperBound * frame)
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
