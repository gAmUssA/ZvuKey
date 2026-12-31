import AVFAudio
import Foundation

nonisolated enum RumbleAudio {
    static let maximumFrames: Int64 = 8 * 16_000

    // Only the keyboard's finalized mono PCM16 WAV is eligible for a whole-clip retry.
    private static func recording(_ url: URL, frames: Int64) throws -> AVAudioFile {
        try Task.checkCancellation()
        guard frames > 0, frames <= KeyboardPCMFile.maxDataBytes / 2 else { throw RumbleError.incomplete }
        let attributes = try FileManager.default.attributesOfItem(atPath: url.path)
        guard attributes[.type] as? FileAttributeType == .typeRegular,
            attributes[.size] as? Int64 == Int64(KeyboardPCMFile.wavHeaderBytes) + 2 * frames
        else { throw RumbleError.incomplete }
        let file = try AVAudioFile(forReading: url)
        let format = file.fileFormat
        guard file.length == frames, format.sampleRate == KeyboardPCMFile.targetSampleRate,
            format.channelCount == 1, format.commonFormat == .pcmFormatInt16
        else { throw RumbleError.incomplete }
        return file
    }

    @concurrent static func validateForRetry(_ url: URL, frames: Int64) async throws {
        _ = try recording(url, frames: frames)
    }

    static func read(_ url: URL, frames: Int64) throws -> [Float] {
        try Task.checkCancellation()
        guard !EmptyCapture.isTooShort(frames: frames, sampleRate: 16_000) else { throw RumbleError.noSpeech }
        let file = try recording(url, frames: frames)
        guard frames <= maximumFrames else { throw RumbleError.duration }
        guard let buffer = AVAudioPCMBuffer(pcmFormat: file.processingFormat, frameCapacity: AVAudioFrameCount(frames))
        else {
            throw RumbleError.memory
        }
        try file.read(into: buffer)
        guard Int64(buffer.frameLength) == frames, let pointer = buffer.floatChannelData?[0] else {
            throw RumbleError.incomplete
        }
        let samples = Array(UnsafeBufferPointer(start: pointer, count: Int(frames)))
        guard samples.allSatisfy(\.isFinite) else { throw RumbleError.incomplete }
        guard try LocalSpeechCheck.containsSpeech(samples[...]) else { throw RumbleError.noSpeech }
        return samples
    }

    static func tokens(for melFrames: Int) -> Int {
        (melFrames / 100) * 13 + (melFrames % 100 + 7) / 8
    }
}

nonisolated enum RumbleVocabulary {
    static func decode(_ ids: ArraySlice<Int32>, vocabulary: Data) throws -> String {
        guard !ids.isEmpty else { throw RumbleError.noSpeech }
        guard ids.count < 96, ids.allSatisfy({ (0..<99_562).contains($0) }),
            vocabulary.starts(with: [75, 86, 79, 67, 1, 0, 0, 0, 46, 133, 1, 0])
        else {
            throw RumbleError.decode
        }
        let pieces = try readPieces(Set(ids), from: vocabulary)
        var data = Data()
        for id in ids {
            guard let piece = pieces[id] else { throw RumbleError.decode }
            data.append(piece)
        }
        guard let decoded = String(data: data, encoding: .utf8) else { throw RumbleError.decode }
        let text = decoded.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { throw RumbleError.noSpeech }
        guard !isLoop(text) else { throw RumbleError.decode }
        return text
    }

    private static func readPieces(_ needed: Set<Int32>, from vocabulary: Data) throws -> [Int32: Data] {
        // KVOC stores raw byte pieces. A Cyrillic character can span two tokens.
        var pieces = [Int32: Data]()
        var offset = 12
        for id: Int32 in 0..<99_630 {
            guard offset + 3 <= vocabulary.count else { throw RumbleError.integrity }
            let count = Int(vocabulary[offset + 1]) + Int(vocabulary[offset + 2]) * 256
            let start = offset + 3
            guard start + count <= vocabulary.count else { throw RumbleError.integrity }
            if needed.contains(id) {
                guard vocabulary[offset] == 0 else { throw RumbleError.decode }
                pieces[id] = vocabulary.subdata(in: start..<(start + count))
                if pieces.count == needed.count { break }
            }
            offset = start + count
        }
        return pieces
    }

    // A generation loop can change words before a valid stop token. Check every
    // position for four cycles and at least twelve words, preserving short repeats.
    static func isLoop(_ text: String) -> Bool {
        let words = text.lowercased().split { $0.isWhitespace || $0.isPunctuation }
        guard words.count >= 12 else { return false }
        for width in 1...(words.count / 4) {
            let required = max(12, width * 4) - width
            var matched = 0
            for index in width..<words.count {
                matched = words[index] == words[index - width] ? matched + 1 : 0
                if matched >= required { return true }
            }
        }
        return false
    }
}
