import Foundation
@testable import HEX
import Testing

struct LocalSpeechCheckTests {
    private let rate = 16_000

    private func fan(seconds: Int = 1) -> [Float] {
        var state: UInt32 = 100
        var low: Float = 0
        return (0..<(seconds * rate)).map { index in
            state = state &* 1_664_525 &+ 1_013_904_223
            let white = Float(Int32(bitPattern: state)) / Float(Int32.max)
            low += 0.35 * (white - low)
            return low * (0.06 + 0.02 * sin(2 * .pi * 0.6 * Float(index) / Float(rate)))
        }
    }

    private func vowel() -> [Float] {
        (0..<rate).map { index in
            let time = Float(index) / Float(rate)
            let envelope = max(0, 1 - abs(time - 0.4) * 6)
            return envelope * sin(2 * .pi * 190 * time)
        }
    }

    @Test func rejectsStationaryAndIntermittentNoise() throws {
        let motor = (0..<rate).map { sin(2 * Float.pi * 125 * Float($0) / Float(rate)) }
        let taps = motor.enumerated().map { index, value in index % 4000 < 480 ? value : 0 }
        for (index, audio) in [fan(), fan(seconds: 8), motor, taps, Array(repeating: 0, count: rate)].enumerated() {
            #expect(try !LocalSpeechCheck.containsSpeech(audio[...]), "Noise case \(index)")
        }
    }

    @Test func acceptsShortQuietAndMaskedSpeechWithoutRelyingOnVolume() throws {
        let audio = vowel()
        let noise = fan()
        for scale: Float in [0.5, 0.02, 0.0004] {
            let quiet = audio.map { $0 * scale }
            #expect(try LocalSpeechCheck.containsSpeech(quiet[2000...]))
        }
        let masked = zip(audio, noise).map { 0.055 * $0 + $1 }
        #expect(try LocalSpeechCheck.containsSpeech(masked[...]))
        #expect(try !LocalSpeechCheck.containsSpeech(audio[..<128]))
        var invalid = audio
        invalid[512] = .nan
        #expect(throws: GigaAMError.decode) { try LocalSpeechCheck.containsSpeech(invalid[...]) }
    }

    @Test func cancellationPrecedesAnalysis() async {
        let task = Task {
            withUnsafeCurrentTask { $0?.cancel() }
            return try LocalSpeechCheck.containsSpeech(fan()[...])
        }
        await #expect(throws: CancellationError.self) { try await task.value }
    }

    @Test(.enabled(if: ProcessInfo.processInfo.environment["ZVUKEY_GIGAAM_FIXTURES"] != nil))
    func realDevChecksTheFullCaptureWithoutATinyASRPack() async throws {
        let path = try #require(ProcessInfo.processInfo.environment["ZVUKEY_GIGAAM_FIXTURES"])
        let files = GigaAMFiles(directory: URL(filePath: path))
        let name = "noiseCheck.\(UUID().uuidString)"
        let decoder = KeyboardGigaAM(guardName: name)
        defer { ParakeetLoadGuard(model: name).forget() }
        let url = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString + ".wav")
        defer { try? FileManager.default.removeItem(at: url) }
        let writer = try KeyboardPCMFile(url: url, inputSampleRate: Double(rate))
        let samples = fan(seconds: 3).map { Int16($0 * 32767) }
        writer.append(samples.withUnsafeBytes { Data($0) })
        #expect(try writer.finish() == Int64(samples.count))
        await #expect(throws: GigaAMError.noSpeech) { try await decoder.transcribe(url, files: files) }
        #expect(decoder.hasCopy(files: files))
    }
}
