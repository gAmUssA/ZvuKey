import Foundation
@testable import HEX
import Testing

struct RumbleAudioTests {
    private var file: URL { FileManager.default.temporaryDirectory.appending(path: UUID().uuidString + ".wav") }

    @Test func requiresTheWholeWAVAndBoundsTheEncoder() throws {
        let url = file
        defer { try? FileManager.default.removeItem(at: url) }
        let writer = try KeyboardPCMFile(url: url, inputSampleRate: 16_000)
        let samples: [Int16] = (0..<128_000).map { index in
            let time = Double(index) / 16_000
            let envelope = max(0, 1 - abs(time - 0.4) * 6)
            return Int16(800 * envelope * sin(2 * .pi * 190 * time))
        }
        writer.append(samples.withUnsafeBytes { Data($0) })
        let frames = try writer.finish()
        #expect(frames == RumbleAudio.maximumFrames)
        #expect(try RumbleAudio.read(url, frames: frames).count == samples.count)
        #expect(throws: RumbleError.incomplete) { try RumbleAudio.read(url, frames: frames - 1) }
        #expect(throws: RumbleError.incomplete) { try RumbleAudio.read(url, frames: frames + 1) }
        #expect(throws: RumbleError.noSpeech) { try RumbleAudio.read(url, frames: 4799) }
        #expect(RumbleAudio.tokens(for: 30) == 4)
        #expect(RumbleAudio.tokens(for: 99) == 13)
        #expect(RumbleAudio.tokens(for: 100) == 13)
        #expect(RumbleAudio.tokens(for: 101) == 14)
        #expect(RumbleAudio.tokens(for: 800) == 104)
        #expect(RumblePack.hint(for: .russian) == 7558)
        #expect(RumblePack.hint(for: .english) == 5688)
        #expect(RumblePack.hint(for: .ukrainian) == nil)
    }

    @Test func silenceAndCancellationStopBeforeInference() async throws {
        let url = file
        defer { try? FileManager.default.removeItem(at: url) }
        let writer = try KeyboardPCMFile(url: url, inputSampleRate: 16_000)
        writer.append(Data(repeating: 0, count: 32_000))
        let frames = try writer.finish()
        #expect(throws: RumbleError.noSpeech) { try RumbleAudio.read(url, frames: frames) }
        let task = Task {
            withUnsafeCurrentTask { $0?.cancel() }
            return try RumbleAudio.read(url, frames: frames)
        }
        await #expect(throws: CancellationError.self) { try await task.value }
    }

    @Test func bytePiecesMustFormCompleteUTF8WithoutControlTokens() throws {
        let header = Data([75, 86, 79, 67, 1, 0, 0, 0, 46, 133, 1, 0])
        let vocabulary = header + Data([0, 1, 0, 0xD0, 0, 1, 0, 0xAF, 0, 1, 0, 32, 1, 1, 0, 65])
        #expect(try RumbleVocabulary.decode([2, 0, 1, 2], vocabulary: vocabulary) == "Я")
        for ids: ArraySlice<Int32> in [[-1], [99_562], [0], [1], [3], ArraySlice(repeating: 0, count: 96)] {
            #expect(throws: RumbleError.decode) { try RumbleVocabulary.decode(ids, vocabulary: vocabulary) }
        }
        #expect(throws: RumbleError.integrity) { try RumbleVocabulary.decode([4], vocabulary: vocabulary) }
        #expect(throws: RumbleError.integrity) {
            try RumbleVocabulary.decode([0], vocabulary: header + Data([0, 5, 0]))
        }
        #expect(throws: RumbleError.decode) { try RumbleVocabulary.decode([0], vocabulary: Data()) }
        #expect(throws: RumbleError.noSpeech) { try RumbleVocabulary.decode([], vocabulary: vocabulary) }
        #expect(throws: RumbleError.noSpeech) { try RumbleVocabulary.decode([2], vocabulary: vocabulary) }
    }

    @Test func rejectsRepetitionWithoutDiscardingNormalShortAnswers() throws {
        #expect(!RumbleVocabulary.isLoop("Да, да, да!"))
        #expect(!RumbleVocabulary.isLoop("One two three four five six seven eight nine ten eleven twelve."))
        #expect(RumbleVocabulary.isLoop("Привет. " + String(repeating: "Да, да, да! ", count: 4)))
        let long = "one two three four five six seven eight nine "
        #expect(RumbleVocabulary.isLoop(String(repeating: long, count: 4)))
        #expect(RumbleVocabulary.isLoop("well " + String(repeating: long, count: 4) + "finished"))
        #expect(RumbleVocabulary.isLoop(String(repeating: "yes ", count: 40) + "okay"))
        #expect(!RumbleVocabulary.isLoop(String(repeating: long, count: 3) + "finished"))
        #expect(!RumbleVocabulary.isLoop(String(repeating: "да ", count: 11) + "точно"))
        #expect(RumbleVocabulary.isLoop(String(repeating: "this phrase repeats ", count: 4)))
        let vocabulary = Data([75, 86, 79, 67, 1, 0, 0, 0, 46, 133, 1, 0, 0, 2, 0, 97, 32])
        let repeated = ArraySlice<Int32>(repeating: 0, count: 12)
        #expect(throws: RumbleError.decode) { try RumbleVocabulary.decode(repeated, vocabulary: vocabulary) }
    }
}
