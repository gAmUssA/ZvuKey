#if DEBUG
import FluidAudio
import Foundation
@testable import HEX
import Testing

extension DictationComparisonTests {
    private struct Sample: Decodable {
        let file: String
        let group: String
        let frames: Int
        let reference: String
        let englishReview: Bool?
    }

    private struct Measurement: Encodable {
        let file: String
        let group: String
        let frames: Int
        let windowed: Bool
        let blocked: Bool
        let elapsed: Double
        let score: DictationComparisonScores
    }

    /// Synthetic 16 kHz fixtures exercise the decoder. The host has no keyboard memory cap.
    @Test(.enabled(if: ProcessInfo.processInfo.environment["ZVUKEY_COMPACT_CASES"] != nil))
    func keyboardUltraComparison() async throws {
        let env = ProcessInfo.processInfo.environment
        let cases = try URL(filePath: #require(env["ZVUKEY_COMPACT_CASES"]), directoryHint: .isDirectory)
        let models = try URL(filePath: #require(env["ZVUKEY_ULTRA_FILES"]), directoryHint: .isDirectory)
        let samples = try JSONDecoder().decode(
            [Sample].self, from: Data(contentsOf: cases.appendingPathComponent("fixture.json"))
        )
        try #require(!samples.isEmpty)
        let files = FileManager.default
        let root = files.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? files.removeItem(at: root) }
        var encoder: URL?
        if let archive = env["ZVUKEY_COMPACT_ARCHIVE"] {
            try #require(CompactUltraModel.included)
            try await CompactUltraInstaller(root: root).install { target in
                try FileManager.default.copyItem(at: URL(filePath: archive), to: target)
            }
            let installed: URL = try #require(CompactUltraModel.installedEncoder(in: root))
            encoder = installed
        }
        let manager = try await KeyboardParakeetLoader.load(
            directory: models, multilingual: true, compactEncoder: encoder
        )
        let compact = encoder != nil
        let results = try await measure(samples, in: cases, using: manager, compact: compact)
        await manager.cleanup()
        #expect(results.contains { !$0.blocked })
        if compact { #expect(results.contains { $0.windowed }) }
        let output = cases.appendingPathComponent(compact ? "compact.json" : "standard.json")
        try JSONEncoder().encode(results).write(to: output, options: .atomic)
    }

    private func measure(
        _ samples: [Sample], in cases: URL, using manager: AsrManager, compact: Bool
    ) async throws -> [Measurement] {
        var results: [Measurement] = []
        for sample in samples {
            try #require(sample.file == URL(filePath: sample.file).lastPathComponent)
            try #require(sample.file.hasSuffix(".wav") && sample.frames > 0)
            let seconds = Double(sample.frames) / 16000
            let accepted = CompactUltraBudget.accepts(seconds)
            var score = DictationComparisonScores()
            let start = Date()
            if accepted {
                let result = try await KeyboardParakeetLoader.transcribe(
                    manager, file: cases.appendingPathComponent(sample.file), seconds: seconds, compact: compact
                )
                if sample.englishReview == true {
                    let text = await EnglishReviewReplayTests.format(result.text, language: "en-US").text
                    score.add(reference: sample.reference, transcript: text, lettersOnly: true)
                } else {
                    score.add(reference: sample.reference, transcript: result.text)
                }
                #expect(score.empty == 0)
            }
            results.append(Measurement(
                file: sample.file, group: sample.group, frames: sample.frames,
                windowed: accepted && compact && CompactUltraBudget.needsWindows(seconds), blocked: !accepted,
                elapsed: Date().timeIntervalSince(start), score: score
            ))
        }
        return results
    }
}
#endif
