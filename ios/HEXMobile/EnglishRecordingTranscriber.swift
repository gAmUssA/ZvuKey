import Foundation

/// A warm keyboard request can borrow V2, but must never reconfigure the app engine.
actor EnglishRecordingTranscriber: LocalTranscribing {
    nonisolated var engine: DictationEngine {
        if #available(iOS 26.0, *) { return .appleSpeech }
        return .onDeviceRecognizer
    }

    var languageName: String { SpeechLanguagePicker.displayName(for: EnglishOnce.language) }

    func prepare(progressHandler: @escaping @Sendable (ModelPreparationProgress) -> Void) async throws {
        try Task.checkCancellation()
    }

    func transcribe(_ audioURL: URL) async throws -> String {
        try await transcribe(audioURL, vocabulary: [])
    }

    func transcribe(_ audioURL: URL, vocabulary: [String]) async throws -> String {
        if #available(iOS 26.0, *) {
            return try await EnglishOnce.transcribe(audioURL, hints: vocabulary).0
        }
        let english = OnDeviceSpeechTranscriber(language: EnglishOnce.language)
        try await english.prepareEnglishOnce()
        return try await english.transcribe(audioURL, vocabulary: vocabulary)
    }
}
