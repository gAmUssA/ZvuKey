import Accelerate
import Foundation

/// Dev can return a confident “Да.” on an empty room. Look for changes in
/// the sound before decoding, independently of absolute volume or words.
nonisolated enum LocalSpeechCheck {
    private static let frame = 512
    private static let hop = frame / 2

    private struct Frame {
        let power: Float
        let brightness: Float
        let voiced: Bool
    }

    static func containsSpeech(_ samples: ArraySlice<Float>) throws -> Bool {
        try Task.checkCancellation()
        guard samples.count >= frame else { return false }
        var frames = [Frame]()
        var varying = false
        var buffer = [Float](repeating: 0, count: hop)
        for start in stride(from: samples.startIndex, through: samples.endIndex - frame, by: hop) {
            try Task.checkCancellation()
            let current = try measure(samples, at: start, buffer: &buffer)
            frames.append(current)
            // Require a roughly 4 dB change within a syllable, so a slowly
            // pulsing motor cannot qualify on pitch alone.
            if !varying {
                let recent = frames.suffix(20).lazy.map(\.power)
                if let high = recent.max(), let low = recent.min() { varying = low < high * 0.4 }
            }
        }
        guard varying, let peak = frames.lazy.map(\.power).max() else { return false }
        return sustainedSpeech(frames, peak: peak)
    }

    private static func measure(
        _ samples: ArraySlice<Float>, at start: Int, buffer: inout [Float]
    ) throws -> Frame {
        // Average adjacent samples, remove DC and measure 32 ms frames at 8 kHz.
        for offset in buffer.indices {
            let index = start + 2 * offset
            buffer[offset] = 0.5 * (samples[index] + samples[index + 1])
        }
        let mean = vDSP.mean(buffer)
        vDSP.add(-mean, buffer, result: &buffer)
        let power = vDSP.sumOfSquares(buffer)
        guard power.isFinite else { throw GigaAMError.decode }
        guard power > 0 else { return Frame(power: 0, brightness: 0, voiced: false) }
        let adjacent = vDSP.dot(buffer.dropLast(), buffer.dropFirst())
        // A repeat between 2 and 14 ms is consistent with a voiced vowel.
        let voiced = (16..<110).contains { lag in
            vDSP.dot(buffer.dropLast(lag), buffer.dropFirst(lag)) > 0.30 * power
        }
        return Frame(power: power, brightness: max(0, 1 - adjacent / power), voiced: voiced)
    }

    private static func sustainedSpeech(_ frames: [Frame], peak: Float) -> Bool {
        var run = 0
        var active = 0
        var longest = 0
        var spectrum = [Float]()
        for sample in frames {
            run = sample.voiced && sample.power >= peak / 16 ? run + 1 : 0
            if run >= 5 { return true }
            if sample.power >= peak / 64 {
                spectrum.append(sample.brightness)
                active += 1
                longest = max(longest, active)
            } else {
                active = 0
            }
        }
        // Unvoiced speech can still change spectral balance. Ignore isolated
        // spikes and quiet gaps when comparing the brighter and darker frames.
        guard longest >= 6 else { return false }
        spectrum.sort()
        let trim = spectrum.count / 10
        return spectrum[spectrum.count - 1 - trim] > 2.5 * spectrum[trim]
    }
}
