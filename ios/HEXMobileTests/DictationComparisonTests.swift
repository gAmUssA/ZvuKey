import CoreML
import FluidAudio
import Foundation
@testable import HEX
import os
import Testing

/// Use one test process per recognizer. Only aggregate scores leave memory.
struct DictationComparisonTests {
    private static let engine = ProcessInfo.processInfo.environment["ZVUKEY_COMPARE_ENGINE"]

    private enum Parakeet: String, CaseIterable {
        case standard = "parakeet-v2"
        case small = "parakeet-110m"
        case smallCPU = "parakeet-110m-cpu"
        case redux = "parakeet-redux"
        case reduxEnglish = "parakeet-redux-english"
        case ultra
        case ultraEnglish = "ultra-english"

        var version: AsrModelVersion {
            switch self {
            case .standard: .v2
            case .small, .smallCPU: .tdtCtc110m
            case .redux, .reduxEnglish: .redux
            case .ultra, .ultraEnglish: .ultra
            }
        }

        var englishHint: Bool { self == .reduxEnglish || self == .ultraEnglish }
        var english: Bool { self == .standard || version == .tdtCtc110m || englishHint }

        var configuration: MLModelConfiguration {
            let config = AsrModels.defaultConfiguration()
            if version == .tdtCtc110m {
                config.computeUnits = self == .smallCPU ? .cpuOnly : .cpuAndNeuralEngine
            }
            return config
        }
    }

    private enum Corpus: String {
        case bilingual = "cases"
        case english = "review"
        case longEnglish = "long-en"
        case longRussian = "long-ru"

        static func resolve(_ setting: String?, engine: String) throws -> Corpus {
            let english = Parakeet(rawValue: engine)?.english == true
            guard let setting else { return english ? .english : .bilingual }
            guard let selected = Corpus(rawValue: setting),
                  !english || selected == .english || selected == .longEnglish else { throw CorpusError.invalid }
            return selected
        }

        var groups: [String] {
            guard self == .longRussian || self == .longEnglish else { return [] }
            let language = self == .longEnglish ? "en" : "ru"
            return ["paused-6", "paused-20", "paused-60", "paused-120", "dense-20", "dense-60"]
                .map { "\(language)-\($0)" }
        }
    }

    @Test func scoringCountsWholeWordsAndIgnoresCaseAndPunctuation() {
        var result = Scores()
        result.add(reference: "Ещё раз, открой GitHub и Docker.", transcript: "еще раз открой github и докер")
        result.add(reference: "one two three", transcript: "one four two")
        #expect(result.words == 9)
        #expect(result.edits == 3)
        #expect(result.exact == 0)
        #expect(result.latinMatches == 3)
        #expect(result.latinWords == 5)
        result.add(reference: "take two", transcript: "")
        #expect(result.edits == 5)
        #expect(result.empty == 1)
        #expect(result.cyrillicClips == 1)
        result.add(reference: "A short call", transcript: "A шорт call", lettersOnly: true)
        #expect(result.cyrillicClips == 2)
        #expect(result.edits == 6)
    }

    @Test func englishReplayKeepsOriginalIndicesAndRequiresBothGroups() throws {
        let request = Clip(group: "request", reference: "Send the notes.")
        let varied = Clip(group: "varied", reference: "The wind changed.")
        let control = Clip(group: "control", reference: "Добрый день.")
        let other = Clip(group: "english", reference: "A plain voice.")
        let stress = Clip(group: "stress", reference: "Short.")
        let prompts = Array(repeating: control, count: 84) + Array(repeating: request, count: 36)
            + Array(repeating: other, count: 12) + Array(repeating: varied, count: 144)
            + Array(repeating: stress, count: 12)
        let replay = try samples(prompts, corpus: .english)
        #expect(replay.count == 180)
        #expect(replay.first?.file == "review-084.wav")
        #expect(replay.last?.file == "review-275.wav")
        #expect(throws: CorpusError.invalid) { try samples(prompts, corpus: .bilingual) }
        #expect(throws: CorpusError.invalid) { try samples(Array(repeating: request, count: 288), corpus: .english) }
        let empty = Clip(group: "en", reference: "")
        #expect(throws: CorpusError.invalid) { try samples(Array(repeating: empty, count: 48), corpus: .bilingual) }
        let standard = try samples(Array(repeating: control, count: 48), corpus: .bilingual)
        #expect(standard.first?.file == "u00.wav")
        #expect(standard.last?.file == "u47.wav")
        #expect(folder("documents", child: "clips") == URL.documentsDirectory.appending(path: "ZvuKeyStudy/clips"))
        #expect(folder("/tmp", child: "clips").path == "/tmp")
    }

    @Test func comparisonSelectsTheLocalCorpusAndRequiresAllSixLengthsInOrder() throws {
        #expect(try Corpus.resolve(nil, engine: "parakeet-v2") == .english)
        #expect(try Corpus.resolve(nil, engine: "parakeet-110m") == .english)
        #expect(try Corpus.resolve(nil, engine: "ultra") == .bilingual)
        #expect(try Corpus.resolve(nil, engine: "gigaam") == .bilingual)
        #expect(try Corpus.resolve("review", engine: "parakeet-redux") == .english)
        #expect(try Corpus.resolve("review", engine: "parakeet-110m") == .english)
        #expect(try Corpus.resolve("long-en", engine: "parakeet-v2") == .longEnglish)
        #expect(try Corpus.resolve("cases", engine: "keyboard-dev") == .bilingual)
        #expect(throws: CorpusError.invalid) { try Corpus.resolve("long-ru", engine: "parakeet-v2") }
        #expect(throws: CorpusError.invalid) { try Corpus.resolve("other", engine: "keyboard-dev") }
        for language in ["ru", "en"] {
            let set = try Corpus.resolve("long-\(language)", engine: "gigaam-dev")
            let clips = set.groups.map { Clip(group: $0, reference: "Clip") }
            let replay = try samples(clips, corpus: set)
            #expect(replay.count == 6)
            #expect(replay.first?.file == "\(language)-paused-6.wav")
            #expect(replay.last?.file == "\(language)-dense-60.wav")
            #expect(throws: CorpusError.invalid) { try samples(clips.reversed(), corpus: set) }
            #expect(throws: CorpusError.invalid) { try samples([], corpus: set) }
        }
        let sample = try memory()
        #expect(sample.peak > 0)
        #expect(sample.peakResident > 0)
        #expect(sample.neural >= 0)
        #expect(sample.available >= 0)
    }

    @Test func cpuControlChangesOnlyTheComputeUnits() throws {
        let control = Parakeet.smallCPU
        #expect(control.version == Parakeet.small.version)
        #expect(control.configuration.computeUnits == .cpuOnly)
        #expect(Parakeet.small.configuration.computeUnits == .cpuAndNeuralEngine)
        #expect(!control.englishHint)
        #expect(try Corpus.resolve(nil, engine: control.rawValue) == .english)
        #expect(try Corpus.resolve("long-en", engine: control.rawValue) == .longEnglish)
        #expect(throws: CorpusError.invalid) { try Corpus.resolve("long-ru", engine: control.rawValue) }
    }

    @Test func englishHintUsesTheSameBilingualWeightsWithEnglishInputs() throws {
        for (base, hinted) in [(Parakeet.redux, Parakeet.reduxEnglish), (.ultra, .ultraEnglish)] {
            #expect(base.version == hinted.version)
            #expect(!base.englishHint)
            #expect(hinted.englishHint)
            #expect(try Corpus.resolve(nil, engine: base.rawValue) == .bilingual)
            #expect(try Corpus.resolve(nil, engine: hinted.rawValue) == .english)
            #expect(try Corpus.resolve("long-en", engine: hinted.rawValue) == .longEnglish)
            #expect(throws: CorpusError.invalid) { try Corpus.resolve("long-ru", engine: hinted.rawValue) }
        }
    }

    @Test(arguments: Parakeet.allCases.filter { $0.version != .ultra }.map(\.rawValue))
    func missingLocalModelFailsWithoutDownloading(_ name: String) async throws {
        let directory = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        do {
            _ = try await Self.recognizer(name, folder: directory, guardName: "missingLocalModel")
            Issue.record("Loaded \(name) without its local files")
        } catch let AsrModelsError.modelNotFound(file, url) {
            #expect(file == "parakeet_vocab.json")
            #expect(url == directory.appending(path: file))
        }
        #expect(!FileManager.default.fileExists(atPath: directory.path))
    }

    @Test(.enabled(if: Self.engine != nil))
    func compareSyntheticSpeech() async throws {
        let environment = ProcessInfo.processInfo.environment
        let selected = try #require(Self.engine)
        let root = try folder(#require(environment["ZVUKEY_COMPARE_CLIPS"]), child: "clips")
        let models = try folder(#require(environment["ZVUKEY_COMPARE_MODEL"]), child: "model")
        let setting = environment["ZVUKEY_COMPARE_SET"]
        if setting == "plan" { return try await writeEncoderPlan(selected, models: models, to: root) }
        let corpus = try Corpus.resolve(setting, engine: selected)
        let english = corpus == .english
        let data = try Data(contentsOf: root.appending(path: "\(corpus.rawValue).json"))
        let clips = try samples(JSONDecoder().decode([Clip].self, from: data), corpus: corpus)
        let guardName = "dictationComparison"
        defer { ParakeetLoadGuard(model: guardName).forget() }

        let baseline = try memory()
        let start = ContinuousClock.now
        let decode = try await Self.recognizer(selected, folder: models, guardName: guardName)
        let startup = milliseconds(start.duration(to: .now))
        var checkpoints = try ["before": baseline, "ready": memory()]
        var scores: [String: Scores] = [:]
        var times: [Double] = []
        var byLength: [String: Double] = [:]
        for (file, clip) in clips {
            let url = root.appending(path: file)
            let began = ContinuousClock.now
            let raw = try await decode(url)
            let elapsed = milliseconds(began.duration(to: .now))
            times.append(elapsed)
            if !corpus.groups.isEmpty {
                checkpoints[clip.group] = try memory()
                byLength[clip.group] = elapsed
            }
            let text = english ? await EnglishReviewReplayTests.format(raw, language: "en-US").text : raw
            scores[clip.group, default: Scores()].add(reference: clip.reference, transcript: text, lettersOnly: english)
        }
        try #require(scores.values.allSatisfy { $0.empty < $0.clips })
        let sorted = times.sorted()
        let mid = sorted.count / 2
        let end = try memory()
        checkpoints["after"] = end
        let first = try #require(times.first)
        let report = Report(
            scores: scores, startupMS: startup, firstMS: first,
            medianMS: (sorted[mid - 1] + sorted[mid]) / 2,
            baselineBytes: baseline.peak, peakBytes: end.peak, checkpoints: checkpoints, decodeMS: byLength
        )
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        let suffix = setting == nil ? "" : "-\(corpus.rawValue)"
        try encoder.encode(report).write(to: root.appending(path: "\(selected)\(suffix).json"), options: .atomic)
    }
}

extension DictationComparisonTests {
    static func recognizer(
        _ name: String, folder: URL, guardName: String
    ) async throws -> (URL) async throws -> String {
        if let parakeet = Parakeet(rawValue: name) {
            if parakeet.version == .ultra { try #require(ParakeetUltraModel.isDownloaded(in: folder)) }
            let models = try AsrModels.loadLocal(
                from: folder, version: parakeet.version, configuration: parakeet.configuration
            )
            let manager = AsrManager(config: ASRConfig(
                parallelChunkConcurrency: 1, streamingThreshold: ASRConstants.maxModelSamples
            ))
            try await manager.loadModels(models)
            let layers = await manager.decoderLayerCount
            return { url in
                var state = TdtDecoderState.make(decoderLayers: layers)
                return try await manager.transcribe(
                    url, decoderState: &state, language: parakeet.englishHint ? .english : nil
                ).text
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

    private func writeEncoderPlan(_ selected: String, models: URL, to root: URL) async throws {
        let model = try #require(Parakeet(rawValue: selected))
        try #require(model.version == .tdtCtc110m)
        let plan = try await DictationEncoderPlan.inspect(
            models.appending(path: "Preprocessor.mlmodelc"), cpuOnly: model == .smallCPU
        )
        try JSONEncoder().encode(plan).write(
            to: root.appending(path: "\(selected)-plan.json"), options: .atomic
        )
    }

    private struct Memory: Encodable {
        let peak: Int
        let peakResident: UInt64
        let neural: Int64
        let available: Int
    }

    private func memory() throws -> Memory {
        var info = task_vm_info_data_t()
        var count = mach_msg_type_number_t(MemoryLayout.size(ofValue: info) / MemoryLayout<natural_t>.size)
        let result = withUnsafeMutablePointer(to: &info) { pointer in
            pointer.withMemoryRebound(to: integer_t.self, capacity: Int(count)) {
                task_info(mach_task_self_, task_flavor_t(TASK_VM_INFO), $0, &count)
            }
        }
        try #require(result == KERN_SUCCESS)
        return Memory(
            peak: Int(info.ledger_phys_footprint_peak), peakResident: info.resident_size_peak,
            neural: info.ledger_tag_neural_nofootprint + info.ledger_tag_neural_nofootprint_compressed,
            available: Int(os_proc_available_memory())
        )
    }

    private func milliseconds(_ duration: Duration) -> Double {
        Double(duration.components.seconds) * 1000 + Double(duration.components.attoseconds) / 1e15
    }

    private struct Clip: Decodable {
        let group: String
        let reference: String
    }

    private enum CorpusError: Error { case invalid }

    private func samples(_ clips: [Clip], corpus: Corpus) throws -> [(file: String, clip: Clip)] {
        guard clips.allSatisfy({ !$0.reference.isEmpty }) else { throw CorpusError.invalid }
        if !corpus.groups.isEmpty {
            guard clips.map(\.group) == corpus.groups else { throw CorpusError.invalid }
            return clips.map { ("\($0.group).wav", $0) }
        }
        if corpus == .english {
            let counts = Dictionary(grouping: clips, by: \.group).mapValues(\.count)
            guard counts == ["request": 36, "varied": 144, "control": 84, "english": 12, "stress": 12]
            else { throw CorpusError.invalid }
            return clips.enumerated().compactMap { index, clip in
                guard clip.group == "request" || clip.group == "varied" else { return nil }
                return (String(format: "review-%03d.wav", index), clip)
            }
        }
        guard clips.count == 48 else { throw CorpusError.invalid }
        return clips.enumerated().map { (String(format: "u%02d.wav", $0.offset), $0.element) }
    }

    private func folder(_ path: String, child: String) -> URL {
        if path == "documents" { return URL.documentsDirectory.appending(path: "ZvuKeyStudy/\(child)") }
        return URL(fileURLWithPath: path, isDirectory: true)
    }

    private struct Report: Encodable {
        let scores: [String: Scores]
        let startupMS: Double
        let firstMS: Double
        let medianMS: Double
        let baselineBytes: Int
        let peakBytes: Int
        let checkpoints: [String: Memory]
        let decodeMS: [String: Double]
    }
}

private struct Scores: Encodable {
    var clips = 0
    var empty = 0
    var cyrillicClips = 0
    var exact = 0
    var edits = 0
    var words = 0
    var latinWords = 0
    var latinMatches = 0

    mutating func add(reference: String, transcript: String, lettersOnly: Bool = false) {
        func tokens(_ text: String) -> [Substring] {
            if lettersOnly { return text.lowercased().split { !$0.isLetter } }
            return text.lowercased().replacingOccurrences(of: "ё", with: "е").split { !$0.isLetter && !$0.isNumber }
        }
        let expected = tokens(reference)
        let actual = tokens(transcript)
        clips += 1
        if actual.isEmpty { empty += 1 }
        if transcript.unicodeScalars.contains(where: { (0x0400 ... 0x04FF).contains($0.value) }) {
            cyrillicClips += 1
        }
        if expected == actual { exact += 1 }
        words += expected.count
        var previous = Array(0 ... actual.count)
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
