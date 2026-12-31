import Foundation
@testable import HEX
import KeyboardTranscribe
import Testing
import os

struct RumbleDecoderTests {
    private static let clips = ProcessInfo.processInfo.environment["ZVUKEY_RUMBLE_CLIPS"]

    @Test func nativeEntryPointsRequireInputs() {
        #expect(!zk_rumble_mel(nil, 16_000, nil, 0, nil, 0))
        #expect(zk_rumble_decode(nil, 0, nil, 0, 7558, nil, 0, nil, nil) == -1)
    }

    @Test func stoppedOrUnsupportedTurnsDoNotOpenThePack() async throws {
        let directory = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        let file = directory.appendingPathExtension("wav")
        defer { try? FileManager.default.removeItem(at: file) }
        let writer = try KeyboardPCMFile(url: file, inputSampleRate: 16_000)
        writer.append(Data(repeating: 0, count: 128_001 * 2))
        #expect(try writer.finish() == 128_001)
        let pack = RumblePack(root: directory)
        let model = UUID().uuidString
        let decoder = RumbleDecoder()
        defer { ParakeetLoadGuard(model: model).forget() }
        func request(_ language: KeyboardPackLanguage, frames: Int64 = 16_000) async throws -> String {
            try await decoder.transcribe(
                file, frames: frames, pack: pack, language: language,
                guardForLoad: { ParakeetLoadGuard(model: model) }
            )
        }
        await #expect(throws: RumbleError.decode) { try await request(.ukrainian) }
        await #expect(throws: RumbleError.duration) { try await request(.english, frames: 128_001) }
        await #expect(throws: RumbleError.noSpeech) { try await request(.russian, frames: 0) }
        ParakeetLoadGuard(model: model).setAside()
        await #expect(throws: RumbleError.load) { try await request(.english) }
    }

    @Test(.enabled(if: clips != nil), .timeLimit(.minutes(2)))
    func realKeyboardHandlesBothLanguagesAndPressure() async throws {
        let source = try URL(filePath: #require(Self.clips))
        let path = try #require(ProcessInfo.processInfo.environment["ZVUKEY_RUMBLE_FIXTURE"])
        let archive = URL(filePath: path)
        let directory = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        let pack = RumblePack(root: directory)
        try await RumbleInstaller(pack: pack).install { destination in
            try FileManager.default.copyItem(at: archive, to: destination)
        }
        let decoder = RumbleDecoder()
        let model = UUID().uuidString
        defer { ParakeetLoadGuard(model: model).forget() }
        for language in [KeyboardPackLanguage.russian, .english] {
            let pcm = source.appending(path: language.rawValue + ".pcm")
            let wav = directory.appending(path: language.rawValue + ".wav")
            let writer = try KeyboardPCMFile(url: wav, inputSampleRate: 16_000)
            writer.append(try Data(contentsOf: pcm))
            let frames = try writer.finish()
            func recognize(available: @escaping @Sendable () -> Int) async throws -> String {
                try await decoder.transcribe(
                    wav, frames: frames, pack: pack, language: language,
                    available: available, guardForLoad: { ParakeetLoadGuard(model: model) }
                )
            }
            if language == .russian {
                await #expect(throws: RumbleError.memory) {
                    try await recognize { RumbleBudget.load - 1 }
                }
                let calls = OSAllocatedUnfairLock(initialState: 0)
                await #expect(throws: RumbleError.memory) {
                    try await recognize {
                        calls.withLock { count in
                            count += 1
                            return count > 6 ? 0 : Int.max
                        }
                    }
                }
                #expect(calls.withLock { $0 } >= 7)
                #expect(!ParakeetLoadGuard(model: model).lastLoadWasInterrupted)
                try await checkWarningDuringLoad(wav, frames: frames, pack: pack)
            }
            let text = try await recognize { Int.max }
            let words = text.lowercased().split { !$0.isLetter }.joined(separator: " ")
            let expected =
                language == .russian ? "привет как у тебя дела" : "can you check the build before the meeting"
            #expect(words == expected)
        }
    }

    @MainActor private func checkWarningDuringLoad(_ url: URL, frames: Int64, pack: RumblePack) async throws {
        let samples = try RumbleAudio.read(url, frames: frames)
        var limits: [Int] = []
        let result = try await KeyboardPackRecognition.finish(
            choice: .init(model: .rumble, language: .russian), feedback: nil,
            recognize: {
                _ = try RumbleEncoder.encode(
                    samples, pack: pack,
                    require: { limit in
                        limits.append(limit)
                        if limit == RumbleBudget.reserve { throw RumbleError.memory }
                    },
                    predict: { _, _ in
                        Issue.record("A pressure warning during load must prevent prediction")
                        throw RumbleError.decode
                    })
                return "unexpected"
            },
            installed: { locale in
                #expect(locale == "ru-RU")
                return ("Вся запись", SpeechLanguage(locale: Locale(identifier: locale), module: .speech))
            })
        #expect(limits == [RumbleBudget.load, RumbleBudget.reserve])
        #expect(result.recognizer == .appleSpeech)
        #expect(result.text == "Вся запись")
    }
}
