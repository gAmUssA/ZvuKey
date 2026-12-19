import CTranscribe
import Foundation
import os

/// The app owns the mapped GGUF and serializes all work. No samples or weights
/// cross the App Group boundary.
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

/// Handles stay inside the transcriber actor. Each utterance or pause-delimited
/// phrase gets a fresh decoder session, so no text carries over.
private final class GigaAMDecoder {
    private static let silenceLogs: Void = transcribe_log_set(nil, nil)
    private let handle: OpaquePointer

    init(path: URL, variant: String) throws {
        _ = Self.silenceLogs
        var parameters = transcribe_model_load_params()
        transcribe_model_load_params_init(&parameters)
        // The keyboard can stop recording after the host has entered the background.
        parameters.backend = TRANSCRIBE_BACKEND_CPU
        var pointer: OpaquePointer?
        let status = path.withUnsafeFileSystemRepresentation {
            transcribe_model_load_file($0, &parameters, &pointer)
        }
        guard status == TRANSCRIBE_OK, let pointer else { throw GigaAMError.load }
        guard let actual = transcribe_model_variant_string(pointer), String(validatingCString: actual) == variant else {
            transcribe_model_free(pointer)
            throw GigaAMError.integrity
        }
        handle = pointer
    }

    deinit { transcribe_model_free(handle) }

    func recognize(_ samples: ArraySlice<Float>) throws -> String {
        guard let count = Int32(exactly: samples.count), count > 0 else { throw GigaAMError.decode }
        var parameters = transcribe_session_params()
        transcribe_session_params_init(&parameters)
        parameters.n_threads = Int32(min(4, max(1, ProcessInfo.processInfo.activeProcessorCount - 1)))
        var session: OpaquePointer?
        guard transcribe_session_init(handle, &parameters, &session) == TRANSCRIBE_OK, let session else {
            throw GigaAMError.load
        }
        defer { withExtendedLifetime(self) { transcribe_session_free(session) } }
        transcribe_set_abort_callback(session, { _ in Task.isCancelled }, nil)
        var options = transcribe_run_params()
        transcribe_run_params_init(&options)
        options.timestamps = TRANSCRIBE_TIMESTAMPS_SEGMENT
        let status = samples.withUnsafeBufferPointer {
            transcribe_run(session, $0.baseAddress, count, &options)
        }
        try Task.checkCancellation()
        if status == TRANSCRIBE_ERR_ABORTED { throw CancellationError() }
        guard status == TRANSCRIBE_OK, let bytes = transcribe_full_text(session),
              let transcript = String(validatingCString: bytes) else { throw GigaAMError.decode }
        return transcript.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
