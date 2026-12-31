import Foundation

nonisolated protocol KeyboardPackFailure: HexDescribedError {
    var fallback: LocalDictationReport.Fallback? { get }
}

nonisolated struct KeyboardPackRetryFailure: HexDescribedError {
    let original: any KeyboardPackFailure
    let retry: any Error

    var errorDescription: String? { original.errorDescription }
}

extension RumbleError: KeyboardPackFailure {}

extension TinyASRError: KeyboardPackFailure {
    nonisolated var fallback: LocalDictationReport.Fallback? {
        switch self {
        case .memory: .memory
        case .load: .loading
        case .integrity: .unavailable
        case .busy: .busy
        case .duration: .duration
        case .decode: .failed
        case .noSpeech: nil
        }
    }
}

@MainActor
enum KeyboardPackRecognition {
    struct Result {
        let text: String
        let language: SpeechLanguage
        let recognizer: DictationRecognizer
    }

    static func finish(
        choice: KeyboardPackChoice, feedback: KeyboardDictationFeedback?,
        recognize: () async throws -> String,
        installed: (String) async throws -> (String, SpeechLanguage)?
    ) async throws -> Result {
        try Task.checkCancellation()
        guard choice.model.languages.contains(choice.language) else { throw RumbleError.decode }
        let language = choice.language
        feedback?.attempted = choice.model.recognizer
        do {
            let text = try await recognize()
            try Task.checkCancellation()
            let spoken = SpeechLanguage(locale: Locale(identifier: language.locale), module: .speech)
            return Result(text: text, language: spoken, recognizer: choice.model.recognizer)
        } catch let error as any KeyboardPackFailure {
            try Task.checkCancellation()
            guard let reason = error.fallback else { throw error }
            feedback?.fallback = reason
            let result: (String, SpeechLanguage)?
            do {
                result = try await installed(language.locale)
            } catch let retry {
                try Task.checkCancellation()
                guard !EmptyCapture.endsQuietly(retry) else { throw retry }
                throw KeyboardPackRetryFailure(original: error, retry: retry)
            }
            try Task.checkCancellation()
            guard let (text, spoken) = result, spoken.locale.language.languageCode?.identifier == language.rawValue
            else {
                throw error
            }
            feedback?.attempted = .appleSpeech
            return Result(text: text, language: spoken, recognizer: .appleSpeech)
        }
    }
}
