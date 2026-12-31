import CoreML
import Darwin
import FluidAudio
import Foundation

/// Standard Parakeet warms up after the first frame. Compact Ultra waits for capture to finish.
/// Both require Neural Engine placement and enough headroom, with Apple Speech as the fallback.
@MainActor
final class KeyboardParakeet {
    static let shared = KeyboardParakeet()

    struct Choice: Equatable {
        let multilingual: Bool
        /// BCP 47: the language the text goes through Hex's steps in.
        let language: String

        var directory: URL { multilingual ? SpeechModelStore.parakeetUltra : SpeechModelStore.parakeetV2 }
        var recognizer: DictationRecognizer {
            if compactEncoder != nil { return .compactUltra }
            return multilingual ? .parakeetUltra : .parakeetV2
        }

        let compactEncoder: URL?
        var encoder: URL { compactEncoder ?? directory.appendingPathComponent(ModelNames.ASR.encoderFile) }
        var label: String {
            if compactEncoder != nil { return "parakeet-ultra-5s" }
            return multilingual ? "parakeet-ultra" : "parakeet-v2"
        }
    }

    struct Transcript {
        let text: String
        let language: SpeechLanguage
        let recognizer: DictationRecognizer?

        var logName: String? {
            guard let recognizer else { return nil }
            if recognizer == .appleSpeech, language.module == .dictation {
                return "Apple Speech (keyboard, DictationTranscriber)"
            }
            return "\(recognizer.name) (keyboard)"
        }
    }

    private struct Loaded {
        let compact: Bool
        let multilingual: Bool
        let manager: AsrManager
        let seconds: Double
        let cold: Bool
        let at: Date
    }

    private var loaded: Loaded?
    private var loadTask: Task<Void, Never>?
    /// Models that didn't load or didn't run on the Neural Engine in this process.
    private var setAside: Set<DictationRecognizer> = []
    /// Whether this process counted what the last one left running (`KeyboardParakeetKillGuard`).
    private var notedLaunch = false
    private var memoryWarnedAt: Date?
    private var isTranscribing = false
    private var releasesAfterTranscription = false
    private var lastNote = ""

    /// A load is under way (the first one compiles the model, and its footprint rises).
    var isLoading: Bool { loadTask != nil }

    /// A load past this is logged; it goes on, and Hex's row stops saying it's getting ready.
    static let loadPatience: TimeInterval = 180
    /// Evidence the model is on the Neural Engine: the keyboard's Neural Engine memory, which
    /// rose 468 MB (V2) and 607 MB (Ultra) on the iPhone 17 Pro (measured on FluidAudio 0.15.5;
    /// re-measure on a physical iPhone on 0.18.5).
    static let neuralEngineEvidence = 100 * KeyboardParakeetBudget.megabyte
    /// After a memory warning, no new load in this process for this long.
    static let reloadAfterWarning: TimeInterval = 300
    /// A load this long compiled the model: on an iPhone 17 Pro on FluidAudio 0.15.5 a load
    /// Core ML had compiled before took 0.3 s, one that compiled 11.6 s (Ultra) to 16.5 s (V2).
    static let compilingLoad: TimeInterval = 5

    private(set) var compactBusy = false
    private var cleanupTask: Task<Void, Never>?

    static var usesCompactUltra: Bool {
        CompactUltraModel.included && CompactUltraSettings().isEnabled && choice()?.compactEncoder != nil
    }

    static func choice(plan: KeyboardParakeetPlan = .current()) -> Choice? {
        if let language = plan.compactUltraLanguage, let encoder = CompactUltraSettings().encoder(for: plan) {
            return Choice(multilingual: true, language: language, compactEncoder: encoder)
        }
        guard let picked = plan.modelChoice else { return nil }
        return Choice(multilingual: picked.model.isMultilingual, language: picked.language, compactEncoder: nil)
    }

    /// After the keyboard's first frame and launch work: notes the keyboard's memory limit for
    /// Hex's download, then loads the model it would use, off the main thread, when it fits.
    /// `memoryWarned`: iOS warned the keyboard's view controller about memory since it opened.
    func warmUp(memoryWarned: Bool = false, afterCapture: Bool = false) {
        guard compactBusy == afterCapture else { return }
        let measured = Self.memory()
        if measured.available > 0 {
            KeyboardParakeetSettings().recordKeyboardLimit(measured.footprint + measured.available)
        }
        if !notedLaunch {
            notedLaunch = true
            KeyboardParakeetKillGuard.noteLaunch()
        }
        // Never load Parakeet alongside the Labs 14-language model inside the keyboard extension.
        if KeyboardCohereNano.wantsTakeover() {
            releaseForOtherModel()
            return
        }
        // No model for this keyboard (`KeyboardParakeetPlan`): Hex reads the same plan and says
        // why itself (a limit under 131 MB, another language, nothing downloaded).
        guard let choice = Self.choice() else {
            // Leave room for Apple Speech when English only has no cached V2.
            if loaded?.compact == true || LanguageSettings().englishOnly { releaseForOtherModel() }
            return
        }
        let compact = choice.compactEncoder != nil
        guard !afterCapture || compact else { return }
        if !compact, loaded?.compact == true { releaseForOtherModel() }
        if compact && !afterCapture {
            if loaded?.compact == false || loadTask != nil { releaseForOtherModel() }
            return
        }
        let settings = KeyboardParakeetSettings()
        if loaded?.multilingual == choice.multilingual, loaded?.compact == compact {
            // Still loaded: say so again if Hex cleared it (the switch turned off and on).
            if settings.keyboardState?.state != .ready {
                settings.setKeyboardState(.ready, multilingual: choice.multilingual)
            }
            return
        }
        // Try again in Hex, or a model Hex removed: what didn't load in this process may load now.
        if settings.purgesCompiled {
            setAside.removeAll()
            KeyboardParakeetKillGuard.forget()
        }
        // A load or transcription of this model ended the keyboard twice in a row: loading it
        // again would most likely end it again, and iOS would show the system keyboard each time.
        if KeyboardParakeetKillGuard.isSetAside(multilingual: choice.multilingual, compact: compact) {
            note("parakeet: \(choice.label) set aside, it ended the keyboard twice in a row \(Self.memory())")
            settings.setKeyboardState(.unavailable, multilingual: choice.multilingual, reason: .loadFailed)
            return
        }
        // A load in flight said `.preparing`; one set aside said why when it was.
        guard loadTask == nil, !setAside.contains(choice.recognizer) else { return }
        // iOS warned this keyboard about memory (this view controller, or within
        // `reloadAfterWarning`): no load, and the page says so rather than what an older
        // keyboard last said.
        if memoryWarned || memoryWarnedAt.map({ Date().timeIntervalSince($0) < Self.reloadAfterWarning }) == true {
            note("parakeet: \(choice.label) not loaded after a memory warning")
            settings.setKeyboardState(.unavailable, multilingual: choice.multilingual, reason: .shortOfMemory)
            return
        }
        let memory = Self.memory()
        let fits = compact ? CompactUltraBudget.canLoad(memory.available)
            : KeyboardParakeetBudget.allowsLoad(footprint: memory.footprint, available: memory.available)
        guard fits else {
            note("parakeet: \(choice.label) not loaded, short of memory \(memory)")
            // What was free goes with it, for Settings' line; it stays on the iPhone.
            settings.setKeyboardState(
                .unavailable, multilingual: choice.multilingual, reason: .shortOfMemory, free: memory.available
            )
            return
        }
        guard NeuralEngine.isAvailable else {
            note("parakeet: no Neural Engine here")
            setAside.insert(choice.recognizer)
            settings.setKeyboardState(.unavailable, multilingual: choice.multilingual, reason: .noNeuralEngine)
            return
        }
        if loaded != nil { release(reason: "language changed") }
        // Hex removed the model the person switched away from: its compiled copy goes too.
        if settings.purgesCompiled {
            settings.purgesCompiled = false
            Self.purgeCompiledModels()
        }
        settings.setKeyboardState(.preparing, multilingual: choice.multilingual)
        KeyboardProbeLog.shared.write("parakeet: loading \(choice.label) \(memory)")
        let started = Date()
        let checksPlanFirst = ProcessInfo.processInfo.operatingSystemVersion.majorVersion < 27
        let loads = KeyboardParakeetKillGuard.loads(multilingual: choice.multilingual, compact: compact)
        loads.begin()
        loadTask = Task { [weak self] in
            var loadedOK = false
            defer { loads.end(loaded: loadedOK) }
            let precheckedPlan = checksPlanFirst ? await Self.plansNeuralEngine(choice) : nil
            if Task.isCancelled { return }
            if let precheckedPlan, !precheckedPlan {
                guard let self else { return }
                self.loadTask = nil
                setAside.insert(choice.recognizer)
                settings.setKeyboardState(.unavailable, multilingual: choice.multilingual, reason: .notOnNeuralEngine)
                KeyboardProbeLog.shared.write("parakeet: \(choice.label) not on the Neural Engine, Apple's speech recognition \(Self.memory())")
                return
            }
            let neuralBefore = Self.memory().neural
            do {
                var manager = try await Self.load(choice)
                let after = Self.memory()
                guard let self, !Task.isCancelled,
                      self.memoryWarnedAt.map({ $0 < started }) ?? true else {
                    await manager.cleanup()
                    return
                }
                let onEngine: Bool
                if let precheckedPlan {
                    onEngine = precheckedPlan
                } else if after.neural - neuralBefore >= Self.neuralEngineEvidence {
                    onEngine = true
                } else if after.neural == 0 {
                    // Release the 4 loaded models BEFORE inspecting MLComputePlan so the encoder
                    // is never resident twice in the 60 MB keyboard extension.
                    await manager.cleanup()
                    if await Self.plansNeuralEngine(choice), !Task.isCancelled,
                       self.memoryWarnedAt.map({ $0 < started }) ?? true {
                        manager = try await Self.load(choice)
                        guard !Task.isCancelled, self.memoryWarnedAt.map({ $0 < started }) ?? true else {
                            await manager.cleanup()
                            return
                        }
                        onEngine = true
                    } else {
                        onEngine = false
                    }
                } else {
                    onEngine = false
                }
                guard !Task.isCancelled else { return }
                self.loadTask = nil
                let seconds = Date().timeIntervalSince(started)
                guard onEngine else {
                    await manager.cleanup()
                    setAside.insert(choice.recognizer)
                    settings.setKeyboardState(.unavailable, multilingual: choice.multilingual, reason: .notOnNeuralEngine)
                    KeyboardProbeLog.shared.write("parakeet: \(choice.label) not on the Neural Engine, Apple's speech recognition \(Self.memory())")
                    return
                }
                let cold = seconds >= Self.compilingLoad
                loaded = Loaded(
                    compact: compact, multilingual: choice.multilingual, manager: manager,
                    seconds: seconds, cold: cold, at: Date()
                )
                loadedOK = true
                settings.recordKeyboardLoad(multilingual: choice.multilingual, compact: compact)
                KeyboardProbeLog.shared.write(
                    "parakeet: \(choice.label) loaded in \(String(format: "%.1f", seconds)) s (\(cold ? "cold" : "warm")) \(after)"
                )
            } catch is CancellationError {
                // A switch may already have started the next model's load.
                if !Task.isCancelled { self?.loadTask = nil }
            } catch {
                guard let self, !Task.isCancelled else { return }
                self.loadTask = nil
                setAside.insert(choice.recognizer)
                settings.setKeyboardState(.unavailable, multilingual: choice.multilingual, reason: .loadFailed)
                KeyboardProbeLog.shared.write("parakeet: \(choice.label) didn't load: \(error) \(Self.memory())")
            }
        }
        if compact { return } // The requesting transcription awaits this load.
        // A load still going isn't one the keyboard can't use, so it's only logged. It used to
        // say `.unavailable`: a keyboard suspended mid-load that came back after 3 minutes said
        // so seconds before the load finished.
        Task { [weak self] in
            try? await Task.sleep(for: .seconds(Self.loadPatience))
            guard let self, self.loadTask != nil, self.loaded == nil else { return }
            KeyboardProbeLog.shared.write("parakeet: \(choice.label) still loading after \(Int(Self.loadPatience)) s")
        }
    }

    /// Transcribes `url` with the loaded model, or returns nil for Apple's speech recognition
    /// (with the reason in the probe log): the experiment off, the model not loaded yet, another
    /// transcription running, a recording longer than `KeyboardParakeetBudget.longestAudio` or
    /// without the room it needs, nothing heard, or an error.
    func transcribe(_ url: URL, audioSeconds: Double, englishOnce: Bool = false,
                    feedback: KeyboardDictationFeedback?) async -> Transcript? {
        let plan = KeyboardParakeetPlan.current(englishOnce: englishOnce)
        guard let choice = Self.choice(plan: plan) else {
            if let reason = plan.fallback { feedback?.fallback = reason }
            return nil
        }
        guard !compactBusy else {
            feedback?.fallback = .busy
            return nil
        }
        guard choice.compactEncoder != nil else {
            return await decode(url, audioSeconds: audioSeconds, choice: choice, feedback: feedback)
        }
        guard !isTranscribing, !KeyboardLocalDictation.microphoneInUse else {
            feedback?.fallback = .busy
            return nil
        }
        guard CompactUltraBudget.accepts(audioSeconds) else {
            feedback?.fallback = .duration
            if loaded?.compact == true {
                release(reason: "outside compact duration")
                await cleanupTask?.value
            }
            return nil
        }
        compactBusy = true
        defer { compactBusy = false }
        await cleanupTask?.value
        if loaded?.compact != true { await loadCompactAfterCapture(choice) }
        guard !Task.isCancelled, Self.choice() == choice, !KeyboardLocalDictation.microphoneInUse else {
            releaseForOtherModel()
            await cleanupTask?.value
            return nil
        }
        KeyboardProbeLog.shared.write("compact Ultra before decode \(Self.memory())")
        let result = await decode(url, audioSeconds: audioSeconds, choice: choice, feedback: feedback)
        if result == nil || Task.isCancelled || !CompactUltraBudget.canRetain(Self.memory().available) {
            release(reason: "compact turn complete")
            await cleanupTask?.value
        }
        KeyboardProbeLog.shared.write("compact Ultra retained=\(loaded?.compact == true) \(Self.memory())")
        return result
    }

    private func loadCompactAfterCapture(_ choice: Choice) async {
        guard loadTask == nil else { return }
        if loaded != nil {
            release(reason: "switch to compact Ultra")
            await cleanupTask?.value
        }
        // Let the stopped WebKit view retire before compiling the encoder.
        try? await Task.sleep(for: .milliseconds(350))
        if !CompactUltraBudget.canLoad(Self.memory().available) {
            try? await Task.sleep(for: .milliseconds(650))
        }
        guard !Task.isCancelled, Self.choice() == choice,
              !KeyboardLocalDictation.microphoneInUse else { return }
        warmUp(afterCapture: true)
        if let pending = loadTask {
            let start = ProcessInfo.processInfo.systemUptime
            while loadTask != nil {
                let timedOut = ProcessInfo.processInfo.systemUptime - start > 90
                if Task.isCancelled || timedOut || Self.memory().available < CompactUltraBudget.reserve {
                    releaseForOtherModel()
                    break
                }
                try? await Task.sleep(for: .milliseconds(50))
            }
            await pending.value
        }
    }

    func shedCompactModelIfNeeded() {
        guard loaded?.compact == true, !isTranscribing,
              Self.memory().available < CompactUltraBudget.captureReserve else { return }
        release(reason: "compact capture pressure")
    }

    private func decode(_ url: URL, audioSeconds: Double, choice: Choice,
                        feedback: KeyboardDictationFeedback?) async -> Transcript? {
        let before = Self.memory()
        func fallback(_ code: LocalDictationReport.Fallback, _ reason: String) -> Transcript? {
            feedback?.fallback = code
            KeyboardProbeLog.shared.write("parakeet: dictation engine=apple (\(reason)) audio=\(String(format: "%.1f", audioSeconds)) s \(before)")
            return nil
        }
        let compact = choice.compactEncoder != nil
        guard let loaded, loaded.multilingual == choice.multilingual, loaded.compact == compact else {
            let settings = KeyboardParakeetSettings()
            let memory = settings.keyboardStateIsMultilingual == choice.multilingual
                && settings.unavailableReason == .shortOfMemory
            let code: LocalDictationReport.Fallback = loadTask != nil ? .loading : (memory ? .memory : .unavailable)
            return fallback(code, loadTask != nil ? "\(choice.label) still loading" : "\(choice.label) not loaded")
        }
        guard !isTranscribing else { return fallback(.busy, "another transcription running") }
        // Recordings past the keyboard's 90 s Parakeet cap hand over to Apple's speech recognition.
        guard audioSeconds <= KeyboardParakeetBudget.longestAudio else {
            return fallback(.duration, "longer than \(Int(KeyboardParakeetBudget.longestAudio)) s")
        }
        let fits = compact
            ? before.available >= KeyboardParakeetBudget.transcribeHeadroom(audioSeconds: audioSeconds)
            : KeyboardParakeetBudget.allowsTranscription(
                footprint: before.footprint, available: before.available, audioSeconds: audioSeconds
            )
        guard fits else {
            return fallback(.memory, "short of memory for \(String(format: "%.0f", audioSeconds)) s of audio")
        }
        isTranscribing = true
        let runs = KeyboardParakeetKillGuard.loads(multilingual: choice.multilingual, compact: loaded.compact)
        runs.begin()
        var ranOK = false
        defer {
            runs.end(loaded: ranOK)
            isTranscribing = false
            if releasesAfterTranscription {
                releasesAfterTranscription = false
                release(reason: "memory warning")
            }
        }
        let sampler = FootprintPeak()
        sampler.start()
        let started = Date()
        do {
            let manager = loaded.manager
            let result = try await KeyboardParakeetLoader.transcribe(
                manager, file: url, seconds: audioSeconds, compact: compact
            )
            try Task.checkCancellation()
            ranOK = true
            let seconds = Date().timeIntervalSince(started)
            let peak = sampler.stop()
            let text = result.text.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !text.isEmpty else { return fallback(.empty, "\(choice.label) heard nothing") }
            KeyboardProbeLog.shared.write(String(
                format: "parakeet: dictation engine=%@ limit=%.0f MB footprint before=%.1f MB peak=%.1f MB load=%.1f s (%@, %.0f s ago) transcribe=%.2f s audio=%.1f s neural=%.0f MB",
                choice.label, Self.mb(before.footprint + before.available), Self.mb(before.footprint), Self.mb(peak),
                loaded.seconds, loaded.cold ? "cold" : "warm", Date().timeIntervalSince(loaded.at), seconds, audioSeconds,
                Self.mb(Self.memory().neural)
            ))
            return Transcript(
                text: text,
                language: SpeechLanguage(locale: Locale(identifier: choice.language), module: .speech),
                recognizer: choice.recognizer
            )
        } catch {
            _ = sampler.stop()
            return fallback(.failed, "\(choice.label) failed: \(error)")
        }
    }

    /// iOS warned the keyboard about memory: the model goes, now or once its transcription
    /// ends, and no new load starts in this process for `reloadAfterWarning`.
    func handleMemoryWarning() {
        memoryWarnedAt = Date()
        if let inFlight = loadTask {
            loadTask = nil
            inFlight.cancel()
            if KeyboardParakeetSettings().isEnabled, let choice = Self.choice() {
                KeyboardParakeetSettings().setKeyboardState(.unavailable, multilingual: choice.multilingual, reason: .shortOfMemory)
            }
            KeyboardProbeLog.shared.write("parakeet: load cancelled for a memory warning \(Self.memory())")
        }
        guard loaded != nil else { return }
        if isTranscribing {
            releasesAfterTranscription = true
        } else {
            release(reason: "memory warning")
        }
    }

    /// Unloads Parakeet when another in-keyboard speech model takes over.
    func releaseForOtherModel() {
        if let inFlight = loadTask {
            loadTask = nil
            inFlight.cancel()
        }
        guard loaded != nil else { return }
        if isTranscribing {
            releasesAfterTranscription = true
        } else {
            release(reason: "another speech model active")
        }
    }

    private func release(reason: String) {
        guard let current = loaded else { return }
        loaded = nil
        cleanupTask = Task { await current.manager.cleanup() }
        if KeyboardParakeetSettings().isEnabled {
            KeyboardParakeetSettings().setKeyboardState(nil)
        }
        KeyboardProbeLog.shared.write("parakeet: released (\(reason)) \(Self.memory())")
    }

    private func note(_ message: String) {
        guard message != lastNote else { return }
        lastNote = message
        KeyboardProbeLog.shared.write(message)
    }

    /// Removes Core ML's compiled copies in the keyboard's Caches (`com.apple.e5rt.e5bundlecache`,
    /// 234 MB for English's model on an iPhone 17 Pro), once Hex removed the model the person
    /// switched away from (`KeyboardParakeetSettings.purgesCompiled`). Only before a load, with
    /// nothing loaded: the picked model compiles again (12 to 17 s, Apple's speech recognition
    /// meanwhile). The Neural Engine's own cache is iOS's (`com.apple.aned`), out of reach.
    nonisolated static func purgeCompiledModels() {
        for folder in KeyboardNeuralLM.compiledCaches where FileManager.default.fileExists(atPath: folder.path) {
            let removed = (try? FileManager.default.removeItem(at: folder)) != nil
            KeyboardProbeLog.shared.write("parakeet: compiled copies \(removed ? "removed" : "not removed") at \(folder.lastPathComponent)")
        }
    }

    // MARK: - Loading

    private nonisolated static func load(_ choice: Choice) async throws -> AsrManager {
        try await KeyboardParakeetLoader.load(
            directory: choice.directory, multilingual: choice.multilingual, compactEncoder: choice.compactEncoder
        )
    }

    /// Whether Core ML puts most of the encoder's work on the Neural Engine.
    nonisolated private static func plansNeuralEngine(_ choice: Choice) async -> Bool {
        await NeuralEngine.share(of: choice.encoder, configuration: AsrModels.defaultConfiguration()) >= 0.5
    }

    // MARK: - Memory

    struct Memory: CustomStringConvertible {
        let footprint: Int
        let available: Int
        /// The Neural Engine's memory for this process, outside the footprint iOS limits.
        let neural: Int

        var description: String {
            String(
                format: "[limit %.0f MB, footprint %.1f MB, available %.1f MB, neural %.0f MB]",
                KeyboardParakeet.mb(footprint + available), KeyboardParakeet.mb(footprint),
                KeyboardParakeet.mb(available), KeyboardParakeet.mb(neural)
            )
        }
    }

    nonisolated static func memory() -> Memory {
        guard let info = processMemory() else { return Memory(footprint: 0, available: os_proc_available_memory(), neural: 0) }
        return Memory(
            footprint: Int(info.phys_footprint),
            available: os_proc_available_memory(),
            neural: Int(info.ledger_tag_neural_nofootprint + info.ledger_tag_neural_nofootprint_compressed)
        )
    }

    nonisolated static func mb(_ bytes: Int) -> Double {
        Double(bytes) / Double(KeyboardParakeetBudget.megabyte)
    }
}

/// The highest footprint while a transcription runs, sampled every 20 ms.
nonisolated final class FootprintPeak: @unchecked Sendable {
    private let lock = NSLock()
    private var peak = 0
    private var timer: DispatchSourceTimer?

    func start() {
        #if DEBUG
        let timer = DispatchSource.makeTimerSource(queue: .global(qos: .utility))
        timer.schedule(deadline: .now(), repeating: .milliseconds(20), leeway: .milliseconds(5))
        timer.setEventHandler { [weak self] in
            self?.record(KeyboardParakeet.memory().footprint)
        }
        timer.resume()
        self.timer = timer
        #else
        record(KeyboardParakeet.memory().footprint)
        #endif
    }

    private func record(_ footprint: Int) {
        lock.withLock { peak = max(peak, footprint) }
    }

    func stop() -> Int {
        timer?.cancel()
        timer = nil
        record(KeyboardParakeet.memory().footprint)
        return lock.withLock { peak }
    }
}

/// A single-language or one-time request always keeps its language. Only the standard
/// route accepts a remote result. A Dev job never silently switches models.
@available(iOS 26.0, *)
@MainActor
enum KeyboardTranscription {
    static func transcribe(
        _ url: URL, hints: [String], audioSeconds: Double, astra: String? = nil,
        pack: KeyboardPackRequest? = nil, frames: Int64 = 0,
        keyboardHints: Bool = false, devLanguage: String? = nil, englishOnce: Bool = false,
        feedback: KeyboardDictationFeedback? = nil
    ) async throws -> KeyboardParakeet.Transcript {
        try Task.checkCancellation()
        if englishOnce {
            return try await englishRecording(url, hints: hints, seconds: audioSeconds, feedback: feedback)
        }
        if let pack {
            return try await packRecording(url, request: pack, frames: frames, hints: hints, feedback: feedback)
        }
        if let astra {
            let settings = LanguageSettings()
            let locale = settings.effectiveDictationLanguage ?? settings.wantedDictationLanguage() ?? "en-US"
            let language = SpeechLanguage(locale: Locale(identifier: locale), module: .speech)
            noteLanguage(language)
            return .init(text: astra, language: language, recognizer: nil)
        }
        if let devLanguage {
            return try await devRecording(url, devLanguage: devLanguage, feedback: feedback)
        }
        if CohereNanoSettings().isEnabled,
           let cohere = await KeyboardCohereNano.shared.transcribe(
               url, audioSeconds: audioSeconds, feedback: feedback
           ) {
            noteLanguage(cohere.language)
            return cohere
        }
        if let parakeet = await KeyboardParakeet.shared.transcribe(
            url, audioSeconds: audioSeconds, feedback: feedback
        ) {
            noteLanguage(parakeet.language)
            return parakeet
        }
        try Task.checkCancellation()
        let started = Date()
        feedback?.attempted = .appleSpeech
        let (text, language) = try await KeyboardSpeech.transcribe(url, hints: hints, keyboardHints: keyboardHints)
        if KeyboardParakeetSettings().isEnabled {
            KeyboardProbeLog.shared.write(String(
                format: "parakeet: dictation engine=apple transcribe=%.2f s audio=%.1f s %@",
                Date().timeIntervalSince(started), audioSeconds, KeyboardParakeet.memory().description
            ))
        }
        noteLanguage(language)
        return .init(text: text, language: language, recognizer: .appleSpeech)
    }

    private static func devRecording(
        _ url: URL, devLanguage: String, feedback: KeyboardDictationFeedback?
    ) async throws -> KeyboardParakeet.Transcript {
        feedback?.attempted = .gigaAMDev
        guard let publication = LanguageSettings().keyboardDevCopy, let files = GigaAMFiles.keyboard else {
            throw GigaAMError.load
        }
        let result = try await KeyboardGigaAM.shared.transcribe(
            url, files: files, measure: feedback?.canMeasureDev == true
        )
        try Task.checkCancellation()
        guard LanguageSettings().keyboardDevCopy == publication else { throw GigaAMError.load }
        feedback?.devTiming = result.timing
        let language = SpeechLanguage(locale: Locale(identifier: devLanguage), module: .speech)
        noteLanguage(language)
        return .init(text: result.text, language: language, recognizer: .gigaAMDev)
    }

    private static func packRecording(
        _ url: URL, request: KeyboardPackRequest, frames: Int64, hints: [String], feedback: KeyboardDictationFeedback?
    ) async throws -> KeyboardParakeet.Transcript {
        let result = try await KeyboardPackRecognition.finish(
            choice: request.choice, feedback: feedback,
            recognize: {
                switch request.files {
                case .tinyASR:
                    guard let stream = request.stream else { throw TinyASRError.load }
                    return try await stream.finish(frames: frames)
                case .rumble(let pack):
                    return try await RumbleDecoder.shared.transcribe(
                        url, frames: frames, pack: pack, language: request.choice.language,
                        available: request.availableMemory, guardForLoad: { KeyboardPackSettings(.rumble).loadGuard }
                    )
                }
            },
            installed: { locale in
                if case .rumble = request.files {
                    try await RumbleAudio.validateForRetry(url, frames: frames)
                }
                return try await InstalledSpeech.transcribe(url, language: locale, hints: hints)
            }
        )
        noteLanguage(result.language)
        return .init(text: result.text, language: result.language, recognizer: result.recognizer)
    }

    private static func englishRecording(
        _ url: URL, hints: [String], seconds: Double, feedback: KeyboardDictationFeedback?
    ) async throws -> KeyboardParakeet.Transcript {
        if let english = await KeyboardParakeet.shared.transcribe(
            url, audioSeconds: seconds, englishOnce: true, feedback: feedback
        ) {
            return english
        }
        try Task.checkCancellation()
        feedback?.attempted = .appleSpeech
        let (text, language) = try await EnglishOnce.transcribe(url, hints: hints)
        return .init(text: text, language: language, recognizer: .appleSpeech)
    }

    /// For Settings' Translate what I say, which checks the pair the keyboard translates.
    private static func noteLanguage(_ language: SpeechLanguage) {
        DictationTranslationSettings().noteKeyboardDictation(in: language.identifier, languages: LanguageSettings())
    }
}
