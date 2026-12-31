import AudioToolbox
import AVFAudio
import Foundation

/// The recorder writes seekable PCM. Keep the original decoder boundaries even when
/// one uninterrupted phrase exceeds a model window.
nonisolated enum GigaAMRecording {
    static func transcribe(_ url: URL, recognize: (ArraySlice<Float>) throws -> String) throws -> String {
        try Task.checkCancellation()
        let file = try AVAudioFile(forReading: url, commonFormat: .pcmFormatFloat32, interleaved: false)
        let format = file.processingFormat
        guard file.length > GigaAMSegments.window,
              format.sampleRate == Double(GigaAMSegments.sampleRate), format.channelCount == 1,
              file.fileFormat.streamDescription.pointee.mFormatID == kAudioFormatLinearPCM
        else {
            let samples = try StreamingAudioResampler.loadMono16kHzWithReport(from: file).samples
            return try decode(GigaAMSegments.ranges(in: samples), recognize: recognize) { samples[$0] }
        }

        let reader = try PCMReader(file)
        let segments = try GigaAMSegments.ranges(sampleCount: Int(file.length), read: reader.read)
        file.framePosition = 0
        return try decode(segments, recognize: recognize, read: reader.read)
    }

    private static func decode(
        _ segments: [Range<Int>],
        recognize: (ArraySlice<Float>) throws -> String,
        read: (Range<Int>) throws -> ArraySlice<Float>
    ) throws -> String {
        var phrases = [String]()
        for span in segments {
            try Task.checkCancellation()
            let samples = try read(span)
            try Task.checkCancellation()
            let phrase: String
            do {
                phrase = try recognize(samples)
            } catch GigaAMError.noSpeech {
                continue
            }
            guard !phrase.isEmpty else {
                throw segments.count == 1 ? GigaAMSegments.emptyResult(in: samples) : GigaAMError.decode
            }
            phrases.append(phrase)
        }
        try Task.checkCancellation()
        guard !phrases.isEmpty else { throw GigaAMError.noSpeech }
        return phrases.joined(separator: " ")
    }

    private struct PCMReader {
        let file: AVAudioFile
        let buffer: AVAudioPCMBuffer

        init(_ file: AVAudioFile) throws {
            let frames = AVAudioFrameCount(GigaAMSegments.sampleRate)
            guard let buffer = AVAudioPCMBuffer(pcmFormat: file.processingFormat, frameCapacity: frames) else {
                throw GigaAMError.decode
            }
            self.file = file
            self.buffer = buffer
        }

        func read(_ span: Range<Int>) throws -> ArraySlice<Float> {
            guard file.framePosition == span.lowerBound else { throw GigaAMError.decode }
            var samples = [Float]()
            samples.reserveCapacity(span.count)
            while samples.count < span.count {
                try Task.checkCancellation()
                let count = min(span.count - samples.count, Int(buffer.frameCapacity))
                try file.read(into: buffer, frameCount: AVAudioFrameCount(count))
                let received = Int(buffer.frameLength)
                guard (1 ... count).contains(received), let channel = buffer.floatChannelData?[0] else {
                    throw GigaAMError.decode
                }
                samples.append(contentsOf: UnsafeBufferPointer(start: channel, count: received))
            }
            return samples[...]
        }
    }
}
