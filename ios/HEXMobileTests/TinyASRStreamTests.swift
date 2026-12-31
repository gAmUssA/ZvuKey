import Foundation
@testable import HEX
import os
import Testing

@Suite(.serialized)
struct TinyASRStreamTests {
    private static let fixtures = ProcessInfo.processInfo.environment["ZVUKEY_TINYASR_FIXTURES"]

    @Test func finalWordsRespectJoiningReplacementAndNoPartials() throws {
        var words = TinyASRWords()
        try words.consume(Data(#"[{"type":"partial","open":[{"text":"discard"}]},{"type":"eou"}]"#.utf8))
        #expect(throws: TinyASRError.noSpeech) { try words.finalized() }
        try words.consume(Data(#"[{"type":"commit","words":[{"text":"Привет"},{"text":"!","join":true}]}]"#.utf8))
        try words.consume(Data(#"[{"type":"commit","words":[{"text":"Hello."}]}]"#.utf8))
        #expect(try words.finalized() == "Привет! Hello.")
        try words.consume(Data(#"[{"type":"replace","words":[{"text":" Привіт. "}]}]"#.utf8))
        #expect(try words.finalized() == "Привіт.")
        for bad in ["[", #"[{"type":"commit"}]"#, #"[{"type":"invented"}]"#] {
            #expect(throws: TinyASRError.decode) { try words.consume(Data(bad.utf8)) }
        }
    }

    @Test func rejectsShortMemoryCancellationAndLongAudioBeforeOpeningTheModel() async {
        let missing = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        let pack = TinyASRPack(root: missing)
        let constrained = TinyASRStream(recording: missing, pack: pack, language: .russian, available: { 1 })
        await #expect(throws: TinyASRError.memory) { try await constrained.finish(frames: 1) }
        let long = TinyASRStream(recording: missing, pack: pack, language: .english)
        await #expect(throws: TinyASRError.duration) { try await long.finish(frames: 1_440_001) }
        let maximum = TinyASRStream(recording: missing, pack: pack, language: .english, available: { 0 })
        await #expect(throws: TinyASRError.memory) { try await maximum.finish(frames: 1_440_000) }
        let cancelled = TinyASRStream(recording: missing, pack: pack, language: .english)
        cancelled.cancel()
        await #expect(throws: CancellationError.self) { try await cancelled.finish(frames: 1) }
        let warned = TinyASRStream(recording: missing, pack: pack, language: .ukrainian)
        warned.memoryWarning()
        await #expect(throws: TinyASRError.memory) { try await warned.finish(frames: 1) }
    }

    @Test(.enabled(if: fixtures != nil), .timeLimit(.minutes(1)))
    func realStreamsUseCompletePCMAndRejectMissingAudio() async throws {
        let directory = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        let source = try URL(filePath: #require(Self.fixtures))
        let pack = try await install(in: directory, from: source)
        let samples: [(KeyboardPackLanguage, String)] = [
            (.russian, "привет, как у тебя дела?"),
            (.english, "can you check the build before the meeting?"),
            (.ukrainian, "привіт, як у тебе справи?")
        ]
        for (language, expected) in samples {
            let raw = try Data(contentsOf: source.appending(path: language.rawValue + ".pcm"))
            let decoded = try await replay(raw, pack: pack, language: language, sampleRate: 16000)
            #expect(decoded.lowercased() == expected)
            let upsampled = raw.withUnsafeBytes { bytes in
                bytes.bindMemory(to: Int16.self).flatMap { value in
                    Array(repeating: value, count: 3)
                }.withUnsafeBytes { Data($0) }
            }
            let resampled = try await replay(upsampled, pack: pack, language: language, sampleRate: 48000)
            #expect(resampled.lowercased() == expected)
        }
        let silence = Data(repeating: 0, count: 160_000)
        await #expect(throws: TinyASRError.noSpeech) {
            try await replay(silence, pack: pack, language: .russian, sampleRate: 16000)
        }
        let file = directory.appending(path: "cut-short.wav")
        let writer = try KeyboardPCMFile(url: file, inputSampleRate: 16000)
        writer.append(silence)
        let frames = try writer.finish()
        for reported in [frames - 1, frames + 1] {
            let stream = TinyASRStream(recording: file, pack: pack, language: .english)
            await #expect(throws: TinyASRError.decode) { try await stream.finish(frames: reported) }
        }
        let budget = OSAllocatedUnfairLock(initialState: true)
        let stream = TinyASRStream(recording: file, pack: pack, language: .english) {
            budget.withLock { first in
                defer { first = false }
                return first ? Int.max : 1
            }
        }
        await #expect(throws: TinyASRError.memory) { try await stream.finish(frames: frames) }
    }

    @Test func aBrokenPackPausesTheNextLoad() async throws {
        let suite = UUID().uuidString
        let store = try #require(UserDefaults(suiteName: suite))
        defer { store.removePersistentDomain(forName: suite) }
        let file = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString + ".wav")
        defer { try? FileManager.default.removeItem(at: file) }
        let writer = try KeyboardPCMFile(url: file, inputSampleRate: 16000)
        writer.append(Data(repeating: 0, count: 16000))
        let frames = try writer.finish()
        let missing = TinyASRPack(root: file)
        func open() -> TinyASRStream {
            TinyASRStream(
                recording: file, pack: missing, language: .english, available: { Int.max },
                guardForLoad: { KeyboardPackSettings(.tinyASR, defaults: UserDefaults(suiteName: suite)).loadGuard }
            )
        }
        let control = KeyboardPackSettings(.tinyASR, defaults: store).loadGuard
        #expect(!control.lastLoadWasInterrupted)
        await #expect(throws: TinyASRError.integrity) { try await open().finish(frames: frames) }
        #expect(control.lastLoadWasInterrupted)
        await #expect(throws: TinyASRError.load) { try await open().finish(frames: frames) }
        control.forget()
        #expect(!control.lastLoadWasInterrupted)
    }

    @Test(.enabled(if: fixtures != nil), .timeLimit(.minutes(1)))
    func fullLengthRecordingRetainsWordsAtBothEndsOfALongPause() async throws {
        let directory = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        let source = try URL(filePath: #require(Self.fixtures))
        let pack = try await install(in: directory, from: source)
        let audio = try Data(contentsOf: source.appending(path: "en.pcm"))
        let padding = 90 * 32000 - 2 * audio.count
        try #require(padding > 0)
        let full = audio + Data(repeating: 0, count: padding) + audio
        let decoded = try await replay(full, pack: pack, language: .english, sampleRate: 16000)
        let sentence = "can you check the build before the meeting?"
        #expect(decoded.lowercased() == sentence + " " + sentence)
    }

    @Test(.enabled(if: fixtures != nil), .timeLimit(.minutes(1)))
    func cancellingALiveDecoderReleasesTheOnlySlotForANewRecording() async throws {
        let directory = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        let source = try URL(filePath: #require(Self.fixtures))
        let pack = try await install(in: directory, from: source)
        let audio = try Data(contentsOf: source.appending(path: "en.pcm"))
        let file = directory.appending(path: "first.wav")
        let (first, frames) = try await start(audio, file: file, pack: pack, language: .english, sampleRate: 16000)
        let other = TinyASRStream(recording: file, pack: pack, language: .english)
        await #expect(throws: TinyASRError.busy) { try await other.finish(frames: frames) }
        first.cancel()
        await #expect(throws: CancellationError.self) { try await first.finish(frames: frames) }
        let sentence = "can you check the build before the meeting?"
        let repeated = Array(repeating: audio + Data(repeating: 0, count: 32000), count: 5)
        let next = try await replay(Data(repeated.joined()), pack: pack, language: .english, sampleRate: 16000)
        #expect(next.lowercased() == Array(repeating: sentence, count: 5).joined(separator: " "))
    }

    private func install(in directory: URL, from source: URL) async throws -> TinyASRPack {
        let pack = TinyASRPack(root: directory)
        try await TinyASRInstaller(pack: pack).install { item, destination, _ in
            try FileManager.default.copyItem(at: source.appending(path: item.rawValue + ".gz"), to: destination)
        }
        return pack
    }

    private func replay(
        _ data: Data, pack: TinyASRPack, language: KeyboardPackLanguage, sampleRate: Double
    ) async throws -> String {
        let file = pack.directory.deletingLastPathComponent().appending(path: UUID().uuidString + ".wav")
        let (decoder, frames) = try await start(
            data, file: file, pack: pack, language: language, sampleRate: sampleRate
        )
        return try await decoder.finish(frames: frames)
    }

    private func start(
        _ data: Data, file: URL, pack: TinyASRPack, language: KeyboardPackLanguage, sampleRate: Double
    ) async throws -> (TinyASRStream, Int64) {
        let (signals, observer) = AsyncStream<Void>.makeStream(bufferingPolicy: .bufferingNewest(1))
        let checks = OSAllocatedUnfairLock(initialState: 0)
        let decoder = TinyASRStream(recording: file, pack: pack, language: language) {
            let count = checks.withLock { counter in
                counter += 1
                return counter
            }
            if count == 3 { observer.yield() }
            return Int.max
        }
        let writer = try KeyboardPCMFile(url: file, inputSampleRate: sampleRate) { decoder.written($0) }
        for offset in stride(from: 0, to: data.count, by: 997) {
            writer.append(data[offset ..< min(data.count, offset + 997)])
        }
        // A second decode block must begin before Stop. No wall-clock sleep or microphone is needed.
        var iterator = signals.makeAsyncIterator()
        _ = try #require(await iterator.next())
        observer.finish()
        return try (decoder, writer.finish())
    }
}
