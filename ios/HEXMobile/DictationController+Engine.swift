import Foundation
import Speech

extension DictationController {
    // MARK: - Which engine dictates (`SpeechEngineChoice`)

    /// At launch. A launch after Hex ended while loading Parakeet doesn't load it again by
    /// itself, or it would end the same way at every launch: from iOS 26 Apple Speech takes
    /// over where it has the language, before it the on-device recognizer always does.
    func prepareAtLaunch(hasCachedModel: Bool) {
        let parakeetLoads = models.loadGuard()
        parakeetLoads.noteLaunch()
        if !englishOnly, prepareOptionalEngineAtLaunch() { return }
        guard #available(iOS 26.0, *) else {
            prepareBeforeAppleSpeechAtLaunch(hasCachedModel: hasCachedModel)
            return
        }
        if englishOnly {
            prepareModel()
            return
        }
        if hasCachedModel && !parakeetLoads.lastLoadWasInterrupted {
            engine = .parakeetV2
            prepareModel()
            return
        }
        let fits = models.engineChoice.parakeetFitsBesideAppleSpeech
        Task { [weak self] in
            guard let self else { return }
            if await Self.appleSpeechLanguage(picked: AppleSpeechTranscriber.preferredLanguage(), parakeetFits: fits) != nil {
                self.engine = .appleSpeech
                self.prepareModel()
            } else {
                self.engine = .parakeetV2
                if hasCachedModel {
                    self.failModel(ParakeetLoadGuard.message)
                }
            }
        }
    }

    private func prepareOptionalEngineAtLaunch() -> Bool {
        if let model = selectedGigaAM {
            models.loadGuard(model.rawValue).noteLaunch()
            if languageSettings.gigaAMChoice() != nil {
                engine = .gigaAM(model)
                prepareModel()
                return true
            }
        }
        return prepareCohereNanoAtLaunch() || prepareMultilingualParakeetAtLaunch()
    }

    /// Settings › Labs › 14-language speech model at launch: takes precedence when enabled,
    /// installed, compiled, and language-compatible. Otherwise the usual engine prepares while
    /// any download or first load runs beside it.
    private func prepareCohereNanoAtLaunch() -> Bool {
        let loads = models.cohereNanoGuard
        loads.noteLaunch()
        let settings = models.cohereNano
        guard settings.isEnabled else {
            if settings.isTurnedOff {
                models.removePartialCohereNano()
            }
            return false
        }
        if loads.lastLoadWasInterrupted, CohereNanoSettings.resolvedLanguage(settings: languageSettings) != nil {
            models.cohereNanoDownload.fail(CohereNanoTranscriber.setAsideMessage)
        }
        guard models.chosenCohereNanoLanguage(languageSettings) != nil,
              models.isCohereNanoInstalled(),
              models.isCohereNanoCompiled else {
            models.cohereNanoDownload.startAutomaticallyIfNeeded()
            return false
        }
        engine = .cohereNano
        prepareModel()
        return true
    }

    /// Once an engine is ready or the 14-language model finishes downloading, loads it beside the
    /// active engine when enabled and supported.
    func syncCohereNano() {
        guard languageSettings.gigaAMChoice() == nil else { return }
        guard models.cohereNano.isEnabled else {
            models.cohereNanoDownload.settle()
            return
        }
        guard let wanted = models.chosenCohereNanoLanguage(languageSettings, ignoringMemory: true) else {
            if !models.cohereNanoDownload.isFailed { models.cohereNanoDownload.settle() }
            return
        }
        guard models.isCohereNanoInstalled() else {
            models.cohereNanoDownload.startAutomaticallyIfNeeded()
            return
        }
        if engine == .cohereNano, isModelReady {
            models.cohereNanoDownload.settle()
            return
        }
        if let choice = models.chosenCohereNanoLanguage(languageSettings) {
            loadCohereNanoBeside(language: choice.identifier, tokenID: choice.tokenID)
        } else if replaceParakeetWithCohereNano(language: wanted.identifier, tokenID: wanted.tokenID) {
            return
        } else {
            models.cohereNanoDownload.fail(
                String(localized: """
                    Not enough memory for the 14-language speech model. ZvuKey is using its usual model.
                    """)
            )
        }
    }

    func cohereNanoLoaded() {
        models.cohereNanoDownload.settle()
    }

    func cohereNanoFailedToLoad(_ error: Error) {
        guard models.cohereNano.isEnabled, !(error is CancellationError) else {
            models.cohereNanoDownload.settle()
            return
        }
        if (error as? CohereNanoTranscriber.TranscriberError) == .notDownloaded
            || !models.isCohereNanoInstalled() {
            models.cohereNanoDownload.settle()
            models.cohereNanoDownload.startAutomaticallyIfNeeded()
            return
        }
        models.cohereNanoGuard.setAside()
        models.cohereNanoDownload.fail(
            Self.switchNotice(for: error) ?? UserFacingError.message(for: error, context: .model)
        )
    }

    /// Until Ultra is compiled for this iOS version, its first load runs beside the current engine.
    private func prepareMultilingualParakeetAtLaunch() -> Bool {
        let loads = models.ultraGuard
        loads.noteLaunch()
        let settings = models.multilingual
        guard settings.isEnabled else {
            // English picked: a download left part-way goes; a complete one stays for a switch back.
            if settings.isTurnedOff {
                models.removeUltraUnlessComplete()
            }
            return false
        }
        if loads.lastLoadWasInterrupted, models.ultraLanguage(languageSettings) != nil {
            multilingualDownload.fail(ParakeetUltraTranscriber.setAsideMessage)
        }
        guard Self.multilingualStep(
            language: models.chosenUltraLanguage(languageSettings),
            downloaded: models.isUltraDownloaded,
            compiled: models.isUltraCompiled
        ) == .dictate else {
            // A first load waits for the engine Hex gets ready meanwhile (its end syncs).
            startMultilingualDownloadIfWanted()
            return false
        }
        engine = .parakeetUltra
        prepareModel()
        return true
    }

    /// What Hex does about Parakeet Ultra: nothing (off, a language it doesn't take, set
    /// aside), download it, load it beside the engine that dictates meanwhile (a first load
    /// compiles for a minute or more), or dictate with it.
    enum MultilingualStep: Equatable {
        case none
        case download
        case loadBeside
        case dictate
    }

    nonisolated static func multilingualStep(language: String?, downloaded: Bool, compiled: Bool) -> MultilingualStep {
        guard language != nil else { return .none }
        guard downloaded else { return .download }
        return compiled ? .dictate : .loadBeside
    }

    /// Starts Parakeet Ultra's download when the experiment wants it and it isn't on the
    /// iPhone, whatever engine is getting ready meanwhile; off Wi-Fi without Use mobile data it
    /// waits for Wi-Fi (`SpeechModelDownloadNetwork`).
    func startMultilingualDownloadIfWanted() {
        guard languageSettings.gigaAMChoice() == nil else { return }
        // Memory left only matters for a load, not a download.
        guard models.chosenUltraLanguage(languageSettings, ignoringMemory: true) != nil,
              !models.isUltraDownloaded else { return }
        downloadNetwork.watch()
        multilingualDownload.start()
    }

    /// A stale tap after a model switch must not authorize a later download.
    func useMobileDataForMultilingualParakeet() {
        guard multilingualDownload.isWaitingForWiFi, models.multilingual.isEnabled,
              languageSettings.gigaAMChoice() == nil, !models.isUltraDownloaded else { return }
        downloadNetwork.allowMobileData(for: .multilingual)
        startMultilingualDownloadIfWanted()
    }

    /// Once an engine is ready, and once the download finishes: downloads Parakeet Ultra, or
    /// loads it beside the engine that dictates, when the experiment wants it and it isn't the
    /// one dictating already.
    func syncMultilingualParakeet() {
        guard languageSettings.gigaAMChoice() == nil else { return }
        guard models.multilingual.isEnabled else {
            multilingualDownload.settle()
            return
        }
        let wantsCohereNano = models.chosenCohereNanoLanguage(languageSettings, ignoringMemory: true) != nil
        if engine == .cohereNano || (wantsCohereNano && models.isCohereNanoInstalled()) { return }
        let language = models.chosenUltraLanguage(languageSettings)
        let wanted = models.chosenUltraLanguage(languageSettings, ignoringMemory: true)
        switch Self.multilingualStep(
            language: wanted,
            downloaded: models.isUltraDownloaded,
            compiled: true
        ) {
        case .none:
            if !multilingualDownload.isFailed { multilingualDownload.settle() }
        case .download:
            startMultilingualDownloadIfWanted()
        case .loadBeside, .dictate:
            if engine == .parakeetUltra, isModelReady {
                multilingualDownload.settle()
            } else if let language {
                loadMultilingualParakeetBeside(language: language)
            } else if let wanted, replaceParakeetWithMultilingual(language: wanted) {
                multilingualDownload.loading()
            } else {
                // Too little memory left to load it now: said, with Try again.
                multilingualDownload.fail(
                    String(localized: "Not enough memory for the multilingual model. ZvuKey is using its usual model.")
                )
            }
        }
    }

    /// Parakeet Ultra loaded: Hex dictates its languages with it from now on.
    func multilingualParakeetLoaded() {
        multilingualDownload.settle()
        keepOnlyThePickedSpeechModel()
    }

    /// Settings › Dictation › Model keeps only the picked model (`SpeechModelChoice.unpicked`):
    /// once the picked one is downloaded and has loaded once, the other's files go, with its
    /// "loaded once" and compile record, and the keyboard clears its compiled copies before its
    /// next load. Whenever Hex comes to the front (launch included) and once Ultra loaded here.
    func keepOnlyThePickedSpeechModel() {
        guard !languageSettings.englishOnly else { return }
        let keyboard = models.keyboard
        let hexModel: KeyboardParakeetPlan.Model? = switch engine {
        case .parakeetV2: .parakeetV2
        case .parakeetUltra: .parakeetUltra
        case .undecided, .appleSpeech, .onDeviceRecognizer, .cohereNano, .gigaAM: nil
        }
        guard let removed = SpeechModelChoice.unpicked(
            picked: models.pickedModel,
            englishDownloaded: models.isEnglishComplete,
            englishLoaded: keyboard.hasLoadedOnce(multilingual: false) || (engine == .parakeetV2 && isModelReady),
            multilingualDownloaded: models.isUltraDownloaded,
            multilingualLoaded: keyboard.hasLoadedOnce(multilingual: true) || models.isUltraCompiled,
            hexDictatesWith: hexModel
        ) else { return }
        switch removed {
        case .parakeetV2:
            models.removeEnglish()
        case .parakeetUltra:
            models.removeUltra()
        }
        keyboard.setLoadedOnce(false, multilingual: removed.isMultilingual)
        if keyboard.keyboardState != nil, keyboard.keyboardStateIsMultilingual == removed.isMultilingual {
            keyboard.setKeyboardState(nil)
        }
        keyboard.purgesCompiled = true
        print("speech model: kept the picked one, removed \(removed)")
    }

    /// Parakeet Ultra didn't load. Missing files download again; anything else sets it aside
    /// (`ParakeetLoadGuard`) until Try again, so Hex doesn't try at every launch.
    func multilingualParakeetFailedToLoad(_ error: Error) {
        guard models.multilingual.isEnabled, !(error is CancellationError) else {
            multilingualDownload.settle()
            return
        }
        if (error as? ParakeetUltraTranscriber.TranscriberError) == .notDownloaded
            || !models.isUltraDownloaded {
            SpeechModelStore.clearComplete(models.ultraDirectory)
            multilingualDownload.settle()
            startMultilingualDownloadIfWanted()
            return
        }
        models.ultraGuard.setAside()
        multilingualDownload.fail(
            Self.switchNotice(for: error) ?? UserFacingError.message(for: error, context: .model)
        )
    }

    /// Try again beside the multilingual model's status: lets a set-aside load try again, and
    /// picks up the download from what's on disk.
    func retryMultilingualParakeet() {
        models.ultraGuard.forget()
        multilingualDownload.settle()
        if models.isUltraDownloaded {
            syncMultilingualParakeet()
        } else if models.chosenUltraLanguage(languageSettings, ignoringMemory: true) != nil {
            downloadNetwork.watch()
            multilingualDownload.restart()
        }
    }

    /// Use English beside the multilingual model's status, as Settings › Dictation › Model does.
    func turnOffMultilingualParakeet() {
        downloadNetwork.forgetMobileData(for: .multilingual)
        models.multilingual.isEnabled = false
        multilingualParakeetChanged()
    }

    /// Before iOS 26: Parakeet loads at launch once downloaded, as before. The recognizer gets
    /// ready at launch only once Speech Recognition is allowed; otherwise setup asks for it
    /// (onboarding's first page, or Set up on home), never a launch by itself.
    private func prepareBeforeAppleSpeechAtLaunch(hasCachedModel: Bool) {
        let choice = models.engineChoice
        let wanted = Self.wantedLanguage()
        let selected = englishOnly ? choice.englishOnlyEngine(v2Cached: hasCachedModel)
            : choice.engine(for: wanted, appleSpeechPicks: false)
        switch selected {
        case .parakeet:
            engine = .parakeetV2
            if hasCachedModel { prepareModel() }
        case .onDeviceRecognizer, .appleSpeech:
            engine = .onDeviceRecognizer
            languageNotice = choice.notice(for: wanted)
            if SFSpeechRecognizer.authorizationStatus() == .authorized {
                // The keyboard's Hex key starts recording in Hex rather than only opening it.
                keyboardBridge.setModelInstalled(true)
                prepareModel()
            }
        }
    }

    /// Whether getting the engine ready downloads a model in Hex: not Apple's on-device
    /// recognizer, whose model iOS keeps.
    var engineDownloads: Bool {
        engine.downloads
    }

    /// The language dictation is meant to be in: delegates to `LanguageSettings.wantedDictationLanguage`.
    nonisolated static func wantedLanguage(settings: LanguageSettings = LanguageSettings()) -> String? {
        settings.wantedDictationLanguage()
    }

    static func defaultTranscriber(
        settings: LanguageSettings = LanguageSettings(),
        models: SpeechModelEnvironment = SpeechModelEnvironment()
    ) async -> any LocalTranscribing {
        if settings.englishOnly {
            return await englishTranscriber(settings: settings, models: models)
        }
        if let choice = settings.gigaAMChoice() {
            return GigaAMTranscriber(choice: choice)
        }
        // Settings › Labs › 14-language speech model takes precedence while enabled and ready.
        if let choice = models.chosenCohereNanoLanguage(settings),
           models.isCohereNanoInstalled(),
           models.isCohereNanoCompiled {
            return models.makeCohereNano(choice.identifier, choice.tokenID)
        }
        // Settings › Dictation › Model: Multilingual, for its languages once it's downloaded and
        // compiled; until then (and off) the engine Hex uses without it.
        if let language = models.chosenUltraLanguage(settings),
           multilingualStep(
               language: language,
               downloaded: models.isUltraDownloaded,
               compiled: models.isUltraCompiled
           ) == .dictate {
            return models.makeUltra(language)
        }
        let choice = models.engineChoice
        guard #available(iOS 26.0, *) else {
            return transcriberBeforeAppleSpeech(choice: choice)
        }
        if let language = await appleSpeechLanguage(
            picked: AppleSpeechTranscriber.preferredLanguage(),
            parakeetFits: choice.parakeetFitsBesideAppleSpeech
        ) {
            return AppleSpeechTranscriber(language: language)
        }
        return ParakeetTranscriber()
    }

    /// Reuse a ready decoder when the shortcut changes but the model does not.
    func nextTranscriber(_ preset: (any LocalTranscribing)?) async -> any LocalTranscribing {
        if let preset { return preset }
        if let current = transcriber as? GigaAMTranscriber, let choice = languageSettings.gigaAMChoice(),
           current.engine == .gigaAM(choice.model) {
            await current.useLanguage(choice.language)
            return current
        }
        let next = await transcriberFactory()
        if next is ParakeetTranscriber, let current = transcriber as? ParakeetTranscriber, isModelReady {
            return current
        }
        return next
    }

    private static func englishTranscriber(
        settings: LanguageSettings,
        models: SpeechModelEnvironment
    ) async -> any LocalTranscribing {
        let selected = models.engineChoice.englishOnlyEngine(v2Cached: models.hasEnglish)
        if selected == .parakeet { return ParakeetTranscriber(cachedOnly: true) }
        if #available(iOS 26.0, *) {
            let language = await AppleSpeechLanguages.english()
                ?? SpeechLanguage(locale: Locale(identifier: "en-US"), module: .dictation)
            return AppleSpeechTranscriber(language: language)
        }
        return OnDeviceSpeechTranscriber(language: OnDeviceSpeechLanguages.resolve(settings: settings) ?? "en-US")
    }

    /// Before iOS 26: Parakeet or the on-device recognizer (`SpeechEngineChoice`), in the
    /// language the recognizer has on this iPhone, else the one wanted, which then says it
    /// isn't available here.
    nonisolated static func transcriberBeforeAppleSpeech(
        choice: SpeechEngineChoice,
        suite: String = KeyboardBridge.appGroup,
        access: SpeechRecognitionAccess = .system,
        resolve: (LanguageSettings) -> String? = { OnDeviceSpeechLanguages.resolve(settings: $0) }
    ) -> any LocalTranscribing {
        let settings = LanguageSettings(defaults: KeyboardBridge.defaults(suiteName: suite))
        let wanted = wantedLanguage(settings: settings)
        guard choice.engine(for: wanted, appleSpeechPicks: false) == .onDeviceRecognizer else {
            return ParakeetTranscriber()
        }
        let language = resolve(settings) ?? wanted ?? "en-US"
        return OnDeviceSpeechTranscriber(language: language, access: access, suite: suite)
    }

    /// The language Apple Speech dictates in, or nil for Parakeet V2, which knows only
    /// English: Apple Speech's pick, unless it is English that Parakeet takes
    /// (`AppleSpeechTranscriber.shouldUse`). With no pick (Speech not answering), English goes
    /// to Parakeet only on an iPhone without `SpeechTranscriber`, and any other language
    /// (`wanted`: the one set, else the keyboard's Automatic follows, else the iPhone's) stays
    /// on Apple Speech, which says it can't dictate it rather than Parakeet hearing Spanish as
    /// English words.
    @available(iOS 26.0, *)
    nonisolated static func appleSpeechLanguage(
        picked: SpeechLanguage?,
        wanted: String? = wantedLanguage(),
        parakeetFits: Bool = ParakeetTranscriber.fitsInMemory,
        hasSpeechTranscriber: Bool = SpeechTranscriber.isAvailable,
        appleSetAside: Bool? = nil
    ) -> SpeechLanguage? {
        if let picked {
            return AppleSpeechTranscriber.shouldUse(
                picked,
                parakeetFits: parakeetFits,
                hasSpeechTranscriber: hasSpeechTranscriber,
                appleSetAside: appleSetAside
            ) ? picked : nil
        }
        guard let wanted else { return nil }
        if SpeechLanguagePicker.isEnglish(wanted) {
            let english = SpeechLanguage(locale: Locale(identifier: wanted), module: .speech)
            let setAside = appleSetAside ?? LanguageSettings().isUnavailable(english.identifier)
            guard hasSpeechTranscriber, !setAside else { return nil }
            return english
        }
        return SpeechLanguage(locale: Locale(identifier: wanted), module: .dictation)
    }

    /// What home says when a preparation failed in a way the next pick gets past: Automatic
    /// set a language aside, or Parakeet found too little memory to load (it set itself aside,
    /// so the next pick is Apple's).
    nonisolated static func switchNotice(for error: Error) -> String? {
        if let unavailable = error as? SpeechModelUnavailable, unavailable.switchedAutomatically {
            return UserFacingError.message(for: unavailable, context: .model)
        }
        if (error as? ParakeetTranscriber.TranscriberError) == .notEnoughMemory {
            return String(localized: "Not enough memory for the speech model. ZvuKey is using Apple's on-device speech recognition.")
        }
        if (error as? CohereNanoTranscriber.TranscriberError) == .notEnoughMemory {
            return String(localized: "Not enough memory for the 14-language speech model. ZvuKey is using its usual model.")
        }
        if (error as? ParakeetUltraTranscriber.TranscriberError) == .notEnoughMemory {
            return String(localized: "Not enough memory for the multilingual model. ZvuKey is using its usual model.")
        }
        return nil
    }
}
