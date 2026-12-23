import FluidAudio
import Foundation
import Testing
@testable import HEX

/// Use one simulator test process per recognizer. Only aggregate scores leave memory.
struct DictationComparisonTests {
    private static let engine = ProcessInfo.processInfo.environment["ZVUKEY_COMPARE_ENGINE"]

    @Test func scoringCountsWholeWordsAndIgnoresCaseAndPunctuation() {
        var result = Scores()
        result.add(reference: "Ещё раз, открой GitHub и Docker.", transcript: "еще раз открой github и докер")
        result.add(reference: "one two three", transcript: "one four two")
        #expect(result.words == 9)
        #expect(result.edits == 3)
        #expect(result.exact == 0)
        #expect(result.latinMatches == 3)
        #expect(result.latinWords == 5)
    }

    @Test(.enabled(if: Self.engine != nil))
    func compareSyntheticSpeech() async throws {
        let environment = ProcessInfo.processInfo.environment
        let selected = try #require(Self.engine)
        let root = URL(fileURLWithPath: try #require(environment["ZVUKEY_COMPARE_CLIPS"]), isDirectory: true)
        let folder = URL(fileURLWithPath: try #require(environment["ZVUKEY_COMPARE_MODEL"]), isDirectory: true)
        let data = try Data(contentsOf: root.appending(path: "cases.json"))
        let clips = try JSONDecoder().decode([Clip].self, from: data)
        try #require(clips.count == 48)
        let guardName = "dictationComparison"
        defer { ParakeetLoadGuard(model: guardName).forget() }

        let baseline = try memoryPeak()
        let start = ContinuousClock.now
        let decode = try await Self.recognizer(selected, folder: folder, guardName: guardName)
        let startup = milliseconds(start.duration(to: .now))
        var scores: [String: Scores] = [:]
        var times: [Double] = []
        for (index, clip) in clips.enumerated() {
            let url = root.appending(path: String(format: "u%02d.wav", index))
            let began = ContinuousClock.now
            let text = try await decode(url)
            times.append(milliseconds(began.duration(to: .now)))
            scores[clip.group, default: Scores()].add(reference: clip.reference, transcript: text)
        }
        let sorted = times.sorted()
        let mid = sorted.count / 2
        let report = Report(
            scores: scores, startupMS: startup, medianMS: (sorted[mid - 1] + sorted[mid]) / 2,
            baselineBytes: baseline, peakBytes: try memoryPeak()
        )
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        try encoder.encode(report).write(to: root.appending(path: "\(selected).json"), options: .atomic)
    }

    static func recognizer(
        _ name: String, folder: URL, guardName: String
    ) async throws -> (URL) async throws -> String {
        if name == "ultra" {
            try #require(ParakeetUltraModel.isDownloaded(in: folder))
            let models = try AsrModels.loadLocal(from: folder, version: .ultra)
            let manager = AsrManager(config: ASRConfig(
                parallelChunkConcurrency: 1, streamingThreshold: ASRConstants.maxModelSamples
            ))
            try await manager.loadModels(models)
            let layers = await manager.decoderLayerCount
            return { url in
                var state = TdtDecoderState.make(decoderLayers: layers)
                return try await manager.transcribe(url, decoderState: &state).text
            }
        }
        let files = GigaAMFiles(directory: folder)
        if name == "keyboard-dev" {
            let keyboard = KeyboardGigaAM(guardName: guardName, copyID: { "fixture" })
            return { try await keyboard.transcribe($0, files: files) }
        }
        let model = try #require(GigaAMModel(rawValue: name))
        let host = GigaAMTranscriber(choice: .init(model: model, language: "ru-RU"), files: files)
        try await host.prepare { _ in }
        return { try await host.transcribe($0) }
    }

    private func memoryPeak() throws -> Int {
        var info = task_vm_info_data_t()
        var count = mach_msg_type_number_t(MemoryLayout.size(ofValue: info) / MemoryLayout<natural_t>.size)
        let result = withUnsafeMutablePointer(to: &info) { pointer in
            pointer.withMemoryRebound(to: integer_t.self, capacity: Int(count)) {
                task_info(mach_task_self_, task_flavor_t(TASK_VM_INFO), $0, &count)
            }
        }
        try #require(result == KERN_SUCCESS)
        return Int(info.ledger_phys_footprint_peak)
    }

    private func milliseconds(_ duration: Duration) -> Double {
        Double(duration.components.seconds) * 1000 + Double(duration.components.attoseconds) / 1e15
    }

    private struct Clip: Decodable {
        let group: String
        let reference: String
    }

    private struct Report: Encodable {
        let scores: [String: Scores]
        let startupMS: Double
        let medianMS: Double
        let baselineBytes: Int
        let peakBytes: Int
    }
}

private struct Scores: Encodable {
    var clips = 0
    var exact = 0
    var edits = 0
    var words = 0
    var latinWords = 0
    var latinMatches = 0

    mutating func add(reference: String, transcript: String) {
        func tokens(_ text: String) -> [Substring] {
            text.lowercased().replacingOccurrences(of: "ё", with: "е").split { !$0.isLetter && !$0.isNumber }
        }
        let expected = tokens(reference)
        let actual = tokens(transcript)
        clips += 1
        if expected == actual { exact += 1 }
        words += expected.count
        var previous = Array(0...actual.count)
        var remaining = actual
        for (index, word) in expected.enumerated() {
            if word.allSatisfy(\.isASCII) {
                latinWords += 1
                if let match = remaining.firstIndex(of: word) {
                    remaining.remove(at: match)
                    latinMatches += 1
                }
            }
            var row = [index + 1]
            for (column, heard) in actual.enumerated() {
                let substitution = previous[column] + (word == heard ? 0 : 1)
                row.append(min(row[column] + 1, previous[column + 1] + 1, substitution))
            }
            previous = row
        }
        edits += previous[actual.count]
    }
}
