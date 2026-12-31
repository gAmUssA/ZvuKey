#if canImport(KeyboardTranscribe)
import KeyboardTranscribe
#else
import CTranscribe
#endif
import Foundation

/// Handles stay inside the transcriber actor. Each utterance or pause-delimited
/// phrase gets a fresh decoder session, so no text carries over.
nonisolated final class GigaAMDecoder {
    private static let silenceLogs: Void = transcribe_log_set(nil, nil)
    private let handle: OpaquePointer
    private let checksSpeech: Bool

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
        checksSpeech = variant == GigaAMModel.developer.artifact.variant
    }

    deinit { transcribe_model_free(handle) }

    func recognize(_ samples: ArraySlice<Float>) throws -> String {
        guard let count = Int32(exactly: samples.count), count > 0 else { throw GigaAMError.decode }
        if checksSpeech, try !LocalSpeechCheck.containsSpeech(samples) { throw GigaAMError.noSpeech }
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
