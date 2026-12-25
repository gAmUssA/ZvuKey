import FluidAudio
import Foundation

/// The preferences, files and downloads behind the optional speech models. The app uses the
/// App Group; tests pass their own, so they never read or change a person's models.
@MainActor
struct SpeechModelEnvironment {
    var multilingual = MultilingualParakeetSettings()
    var cohereNano = CohereNanoSettings()
    var keyboard = KeyboardParakeetSettings()
    /// The app's own defaults: interrupted loads and compile records.
    var loadDefaults = UserDefaults.standard
    var englishDirectory = ParakeetTranscriber.cacheDirectory
    var ultraDirectory = ParakeetUltraModel.directory
    var cohereNanoDownload = CohereNanoDownload.shared
    var isCohereNanoInstalled: () -> Bool = { CohereNanoModelStore.isInstalled() }
    var removePartialCohereNano: () -> Void = { CohereNanoInstaller.removePartial() }
    var network = SpeechModelDownloadNetwork.shared
    var makeUltraDownload: () -> ParakeetUltraDownload = { ParakeetUltraDownload() }
    var makeUltra: (String) -> any LocalTranscribing = { ParakeetUltraTranscriber(language: $0) }
    var makeCohereNano: (String, Int32) -> any LocalTranscribing = {
        CohereNanoTranscriber(language: $0, tokenID: $1)
    }

    var startKeyboardDownload: () -> Void = { KeyboardParakeetDownload.shared.startIfWanted() }
    var moveLegacyDownloads: () -> Void = { SpeechModelStore.moveLegacyDownloads() }

    func loadGuard(_ model: String = "parakeet") -> ParakeetLoadGuard {
        ParakeetLoadGuard(model: model, defaults: loadDefaults)
    }

    var engineChoice: SpeechEngineChoice {
        var choice = SpeechEngineChoice.current
        choice.parakeetSetAside = loadGuard().lastLoadWasInterrupted
        return choice
    }

    var pickedModel: SpeechModelChoice { multilingual.isEnabled ? .multilingual : .english }

    // MARK: - Parakeet V2

    var hasEnglish: Bool { AsrModels.modelsExist(at: englishDirectory, version: .v2) }
    var isEnglishComplete: Bool { SpeechModelStore.isComplete(englishDirectory) }

    func removeEnglish() {
        try? FileManager.default.removeItem(at: englishDirectory)
        ParakeetCompileRecord(defaults: loadDefaults).forget()
    }

    // MARK: - Parakeet Ultra

    var ultraGuard: ParakeetLoadGuard { loadGuard(ParakeetUltraTranscriber.loadGuardModel) }
    var isUltraDownloaded: Bool { ParakeetUltraModel.isDownloaded(in: ultraDirectory) }
    var isUltraCompiled: Bool {
        ParakeetCompileRecord(key: ParakeetUltraTranscriber.compileRecordKey, defaults: loadDefaults).isCurrent
    }

    /// The language Ultra would dictate, before memory and earlier failed loads count.
    func ultraLanguage(_ languages: LanguageSettings) -> String? {
        multilingual.language(set: languages.dictationLanguage, keyboard: languages.keyboardDictationLanguage())
    }

    func chosenUltraLanguage(_ languages: LanguageSettings, ignoringMemory: Bool = false) -> String? {
        let setAside = ultraGuard.lastLoadWasInterrupted
        let language = ultraLanguage(languages)
        return ignoringMemory
            ? ParakeetUltraTranscriber.chosenLanguage(language: language, availableMemory: 0, setAside: setAside)
            : ParakeetUltraTranscriber.chosenLanguage(language: language, setAside: setAside)
    }

    func removeUltra() { ParakeetUltraModel.remove(from: ultraDirectory) }
    func removeUltraUnlessComplete() { ParakeetUltraModel.removeUnlessComplete(from: ultraDirectory) }

    // MARK: - 14-language model

    var cohereNanoGuard: ParakeetLoadGuard { loadGuard(CohereNanoTranscriber.loadGuardModel) }
    var isCohereNanoCompiled: Bool {
        ParakeetCompileRecord(key: CohereNanoTranscriber.compileRecordKey, defaults: loadDefaults).isCurrent
    }

    func chosenCohereNanoLanguage(
        _ languages: LanguageSettings,
        ignoringMemory: Bool = false
    ) -> (identifier: String, tokenID: Int32)? {
        let setAside = cohereNanoGuard.lastLoadWasInterrupted
        return ignoringMemory
            ? CohereNanoTranscriber.chosenLanguage(
                settings: cohereNano, languageSettings: languages, availableMemory: 0, setAside: setAside
            )
            : CohereNanoTranscriber.chosenLanguage(
                settings: cohereNano, languageSettings: languages, setAside: setAside
            )
    }
}
