import AVFAudio
import Foundation
import Speech

/// A single recording never changes the app's prepared model or the shared language.
nonisolated enum EnglishOnce {
    static let language = "en-US"

    enum Failure: HexDescribedError, NoSpeechError {
        case missing, empty

        var errorDescription: String? {
            switch self {
            case .missing: String(localized: "Set up English dictation in ZvuKey first.")
            case .empty: String(localized: "No speech heard.")
            }
        }

        var meansNoSpeech: Bool { self == .empty }
    }

    static func installed(speech: [Locale], dictation: [Locale]) -> SpeechLanguage? {
        InstalledSpeech.installed(for: language, speech: speech, dictation: dictation)
    }

    @available(iOS 26.0, *)
    static func transcribe(_ url: URL, hints: [String]) async throws -> (String, SpeechLanguage) {
        guard let result = try await InstalledSpeech.transcribe(url, language: language, hints: hints) else {
            throw Failure.missing
        }
        return result
    }
}

/// A single recording may use an installed locale without reserving assets or changing the saved language.
nonisolated enum InstalledSpeech {
    static func installed(for language: String, speech: [Locale], dictation: [Locale]) -> SpeechLanguage? {
        guard let code = Locale(identifier: language).language.languageCode else { return nil }
        for (kind, locales) in [(SpeechModuleKind.speech, speech), (.dictation, dictation)] {
            let matches = locales.filter { $0.language.languageCode == code }
            if let locale = matches.first(where: { $0.identifier(.bcp47) == language }) ?? matches.first {
                return SpeechLanguage(locale: locale, module: kind)
            }
        }
        return nil
    }

    @available(iOS 26.0, *)
    static func transcribe(
        _ url: URL, language requested: String, hints: [String]
    ) async throws -> (String, SpeechLanguage)? {
        try Task.checkCancellation()
        let speech = SpeechTranscriber.isAvailable ? await SpeechTranscriber.installedLocales : []
        let dictation = await DictationTranscriber.installedLocales
        try Task.checkCancellation()
        guard let language = installed(for: requested, speech: speech, dictation: dictation) else { return nil }
        let module = AppleSpeechModule(language)
        let analyzer = SpeechAnalyzer(
            modules: [module.module],
            options: .init(priority: .userInitiated, modelRetention: .whileInUse)
        )
        if !hints.isEmpty {
            let context = AnalysisContext()
            context.contextualStrings[.general] = hints
            try await analyzer.setContext(context)
        }
        let file = try AVAudioFile(forReading: url)
        try await analyzer.start(inputAudioFile: file, finishAfterFile: true)
        let text = try await module.finalText()
        try Task.checkCancellation()
        guard !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { throw EnglishOnce.Failure.empty }
        return (text, language)
    }
}
