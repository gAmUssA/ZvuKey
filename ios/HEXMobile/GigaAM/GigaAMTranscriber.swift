import Foundation
import os

/// The app keeps its own decoder. The keyboard experiment has a separate lifetime.
actor GigaAMTranscriber: LocalTranscribing {
    nonisolated let engine: DictationEngine
    private let model: GigaAMModel
    private(set) var languageIdentifier: String
    private let files: GigaAMFiles
    private var decoder: GigaAMDecoder?

    init(choice: GigaAMChoice, files: GigaAMFiles = GigaAMFiles()) {
        model = choice.model
        languageIdentifier = choice.language
        self.files = files
        engine = .gigaAM(choice.model)
    }

    /// Both languages use the same weights, without a decoding hint. A space-bar
    /// swipe only changes the formatting language for the next recording.
    func useLanguage(_ language: String) {
        languageIdentifier = language
    }

    var languageName: String { SpeechLanguagePicker.displayName(for: languageIdentifier) }

    func prepare(progressHandler: @escaping @Sendable (ModelPreparationProgress) -> Void) async throws {
        try Task.checkCancellation()
        guard decoder == nil else { return }
        let guardState = ParakeetLoadGuard(model: model.rawValue)
        guard !guardState.lastLoadWasInterrupted else { throw GigaAMError.load }
        let path = files.file(model)
        guard files.contains(model) else { throw GigaAMError.integrity }
        progressHandler(.init(fractionCompleted: 0.1, detail: String(localized: "Verifying GigaAM")))
        try model.artifact.verify(path)
        try Task.checkCancellation()
        guard model.hasRoom(availableBytes: UInt64(os_proc_available_memory())) else {
            throw GigaAMError.insufficientMemory
        }
        progressHandler(.init(fractionCompleted: 0.8, detail: String(localized: "Loading GigaAM")))
        guardState.begin()
        defer { guardState.end(loaded: decoder != nil) }
        let loaded = try GigaAMDecoder(path: path, variant: model.artifact.variant)
        try Task.checkCancellation()
        decoder = loaded
        progressHandler(.init(fractionCompleted: 1, detail: model.name))
    }

    func transcribe(_ audioURL: URL) async throws -> String {
        try Task.checkCancellation()
        guard let decoder else { throw GigaAMError.load }
        let samples = try StreamingAudioResampler.loadMono16kHz(from: audioURL)
        let segments = try GigaAMSegments.ranges(in: samples)
        var phrases = [String]()
        for segment in segments {
            try Task.checkCancellation()
            let phrase = try decoder.recognize(samples[segment])
            guard !phrase.isEmpty else {
                throw segments.count == 1 ? GigaAMError.noSpeech : GigaAMError.decode
            }
            phrases.append(phrase)
        }
        try Task.checkCancellation()
        return phrases.joined(separator: " ")
    }
}

extension GigaAMModel {
    /// Leave headroom for the encoder workspace in addition to the mapped weights.
    func hasRoom(availableBytes: UInt64) -> Bool {
        availableBytes == 0 || availableBytes >= UInt64(artifact.bytes) + (384 << 20)
    }
}
