import Foundation

extension TinyASRSettings {
    nonisolated var loadGuard: ParakeetLoadGuard {
        ParakeetLoadGuard(model: "keyboardTinyASR.v1", defaults: defaults ?? .standard)
    }

    @MainActor
    func active(hasFiles: @autoclosure () -> Bool) -> TinyASRLanguage? {
        guard let preferred, hasFiles(), !loadGuard.lastLoadWasInterrupted else { return nil }
        return preferred
    }

    @MainActor
    func switchLanguage(to locale: String?) {
        guard preferred != nil, let locale,
              let choice = TinyASRLanguage.allCases.first(where: { $0.locale == locale }) else { return }
        language = choice
    }
}

/// Unlike an app recording, a TinyASR turn cannot be recovered in another field or after hiding.
@MainActor
final class TinyASRRequest {
    let language: TinyASRLanguage
    let pack: TinyASRPack
    private let field: AstraField
    private(set) var stream: TinyASRStream?

    init?(language: TinyASRLanguage, pack: TinyASRPack?, field: AstraField?) {
        guard let pack, let field, field.permitsLocalRecognition else { return nil }
        self.language = language
        self.pack = pack
        self.field = field
    }

    func openRecording(at url: URL, sampleRate: Double) throws -> KeyboardPCMFile {
        guard stream == nil else { throw TinyASRError.busy }
        let decoder = TinyASRStream(
            recording: url, pack: pack, language: language, guardForLoad: { TinyASRSettings().loadGuard }
        )
        let file = try KeyboardPCMFile(url: url, inputSampleRate: sampleRate) { decoder.written($0) }
        stream = decoder
        return file
    }

    func matches(field current: AstraField?, language selected: TinyASRLanguage?) -> Bool {
        field == current && language == selected
    }
}

extension TinyASRError {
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
enum TinyASRRecognition {
    struct Result {
        let text: String
        let language: SpeechLanguage
        let recognizer: DictationRecognizer
    }

    static func finish(
        language: TinyASRLanguage, feedback: KeyboardDictationFeedback?,
        recognize: () async throws -> String,
        installed: (String) async throws -> (String, SpeechLanguage)?
    ) async throws -> Result {
        try Task.checkCancellation()
        feedback?.attempted = .tinyASRLite
        do {
            let text = try await recognize()
            try Task.checkCancellation()
            let spoken = SpeechLanguage(locale: Locale(identifier: language.locale), module: .speech)
            return Result(text: text, language: spoken, recognizer: .tinyASRLite)
        } catch let error as TinyASRError {
            try Task.checkCancellation()
            guard let reason = error.fallback else { throw error }
            feedback?.fallback = reason
            guard let (text, spoken) = try await installed(language.locale) else { throw error }
            try Task.checkCancellation()
            guard spoken.locale.language.languageCode?.identifier == language.rawValue else { throw error }
            feedback?.attempted = .appleSpeech
            return Result(text: text, language: spoken, recognizer: .appleSpeech)
        }
    }
}
