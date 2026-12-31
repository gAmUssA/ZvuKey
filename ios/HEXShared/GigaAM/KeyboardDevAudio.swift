import Accelerate
import AVFAudio
import Foundation

/// The keyboard writes mono 16 kHz WAV. Read one bounded window at a time
/// and seek back to the split so even long recordings use the same memory.
nonisolated enum KeyboardDevAudio {
    private static let rate = GigaAMSegments.sampleRate
    private static let window = KeyboardDevBudget.window

    static func transcribe(_ url: URL, recognize: (ArraySlice<Float>) throws -> String) throws -> String {
        let input = try AVAudioFile(forReading: url)
        let format = input.processingFormat
        guard format.sampleRate == Double(rate), format.channelCount == 1,
              let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(window))
        else { throw GigaAMError.decode }
        let minimum = Int(EmptyCapture.minimumDuration * Double(rate))
        guard input.length >= minimum else { throw GigaAMError.noSpeech }
        var start: AVAudioFramePosition = 0
        var phrases = [String]()
        while start < input.length {
            try Task.checkCancellation()
            let remaining = Int(input.length - start)
            let count = min(window, remaining)
            input.framePosition = start
            let samples = try read(input, into: buffer, count: count)
            let end = remaining <= window ? count : boundary(in: samples, limit: min(window, remaining - minimum))
            let segment = samples[..<end]
            start += AVAudioFramePosition(end)
            guard vDSP.maximumMagnitude(segment) > 0.0001 else { continue }
            let phrase: String
            do {
                phrase = try recognize(segment)
            } catch GigaAMError.noSpeech {
                continue
            }
            guard !phrase.isEmpty else {
                guard start == input.length, phrases.isEmpty else { throw GigaAMError.decode }
                guard input.length <= window else { throw GigaAMError.noSpeech }
                throw GigaAMSegments.emptyResult(in: segment)
            }
            phrases.append(phrase)
        }
        try Task.checkCancellation()
        guard !phrases.isEmpty else { throw GigaAMError.noSpeech }
        return phrases.joined(separator: " ")
    }

    private static func read(_ input: AVAudioFile, into buffer: AVAudioPCMBuffer, count: Int) throws -> [Float] {
        try input.read(into: buffer, frameCount: AVAudioFrameCount(count))
        guard buffer.frameLength == count, let channel = buffer.floatChannelData?[0] else {
            throw GigaAMError.decode
        }
        let samples = Array(UnsafeBufferPointer(start: channel, count: count))
        guard samples.allSatisfy(\.isFinite) else { throw GigaAMError.decode }
        return samples
    }

    /// Prefer the middle of a pause in the second half. For continuous
    /// speech use the quietest 50 ms and leave a decodable final window.
    private static func boundary(in samples: [Float], limit: Int) -> Int {
        let step = rate / 20
        var quietest = Float.infinity
        var split = limit
        var longest = 0
        var silence = 0
        for end in stride(from: window / 2, through: limit, by: step) {
            let rms = vDSP.rootMeanSquare(samples[(end - step)..<end])
            silence = rms < 0.001 ? silence + step : 0
            if silence >= 3 * step, silence >= longest {
                longest = silence
                split = end - silence / 2
            } else if longest == 0, rms < quietest {
                quietest = rms
                split = end - step / 2
            }
        }
        return split
    }
}
