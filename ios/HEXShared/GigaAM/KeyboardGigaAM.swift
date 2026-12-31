import AVFAudio
import Foundation
import os

/// The file is mapped. The budget covers capture, the decoder workspace and
/// an eight-second window, which added about 26 MiB in the simulator probe.
nonisolated enum KeyboardDevBudget {
    static let window = 8 * GigaAMSegments.sampleRate
    static let start = 56 << 20
    static let load = 40 << 20
    static let decode = 32 << 20

    static func available() -> Int {
        #if targetEnvironment(simulator)
        // The simulator has no extension memory limit. Still exercise all
        // admission checks with injected values in the budget tests.
        return Int.max
        #else
        return Int(os_proc_available_memory())
        #endif
    }
}

/// One decoder per recording. All verification, mapping, recognition and
/// teardown run serially off the main actor, including interrupted jobs.
actor KeyboardGigaAM {
    static let shared = KeyboardGigaAM()
    private let copyID: @Sendable () -> String?
    private let loadGuard: @Sendable (String?) -> ParakeetLoadGuard
    private var verified: VerifiedDevCopy?

    // A fresh verified copy, like a new build, gets another chance.
    init(
        guardName: String = "keyboardGigaAMDev",
        copyID: @escaping @Sendable () -> String? = { LanguageSettings().keyboardDevCopy }
    ) {
        let build = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? ""
        self.copyID = copyID
        loadGuard = { ParakeetLoadGuard(model: guardName, build: build + "/" + ($0 ?? "")) }
        loadGuard(copyID()).noteLaunch()
    }

    nonisolated func canStart(
        available: Int = KeyboardDevBudget.available(),
        files: @autoclosure () -> GigaAMFiles? = .keyboard
    ) -> Bool {
        available >= KeyboardDevBudget.start && hasCopy(files: files())
    }

    nonisolated func hasCopy(files: GigaAMFiles? = .keyboard) -> Bool {
        guard !loadGuard(copyID()).lastLoadWasInterrupted, let files else { return false }
        return GigaAMModel.developer.artifact.hasExpectedSize(files.file(.developer))
    }

    func transcribe(
        _ audio: URL,
        files: GigaAMFiles,
        available: @Sendable () -> Int = KeyboardDevBudget.available
    ) throws -> String {
        try transcribe(audio, files: files, measure: false, available: available).text
    }

    func transcribe(
        _ audio: URL,
        files: GigaAMFiles,
        measure: Bool,
        available: @Sendable () -> Int = KeyboardDevBudget.available
    ) throws -> (text: String, timing: KeyboardDevTiming?) {
        try Task.checkCancellation()
        let publication = copyID()
        let state = loadGuard(publication)
        guard !state.lastLoadWasInterrupted else { throw GigaAMError.load }
        var completed = false
        state.begin()
        defer { state.end(loaded: completed) }
        do {
            let result = try decode(
                audio, path: files.file(.developer), publication: publication, measure: measure, available: available
            )
            completed = true
            return result
        } catch let error as GigaAMError {
            // Avoid losing another phrase after a model failure. A silent or undecodable
            // recording alone should not set the model aside.
            switch error {
            case .insufficientMemory, .load, .integrity: state.setAside()
            case .download, .decode, .noSpeech, .audibleEmpty: break
            }
            throw error
        }
    }

    private func decode(
        _ audio: URL,
        path: URL,
        publication: String?,
        measure: Bool,
        available: () -> Int
    ) throws -> (text: String, timing: KeyboardDevTiming?) {
        let previous = verified
        verified = nil
        guard available() >= KeyboardDevBudget.load else { throw GigaAMError.insufficientMemory }
        let start = measure ? ContinuousClock.now : nil
        let artifact = GigaAMModel.developer.artifact
        let copy = try VerifiedDevCopy(path, artifact: artifact, publication: publication, previous: previous)
        guard available() >= KeyboardDevBudget.load else { throw GigaAMError.insufficientMemory }
        // The native decoder opens by path. Reject a repair on either side of that open.
        try copy.validate(path, publication: copyID())
        let checked = measure ? ContinuousClock.now : nil
        let decoder = try GigaAMDecoder(path: path, variant: artifact.variant)
        try copy.validate(path, publication: copyID())
        let loaded = measure ? ContinuousClock.now : nil
        let text = try KeyboardDevAudio.transcribe(audio) { samples in
            guard available() >= KeyboardDevBudget.decode else { throw GigaAMError.insufficientMemory }
            return try decoder.recognize(samples)
        }
        try copy.validate(path, publication: copyID())
        if publication != nil { verified = copy }
        guard let start, let checked, let loaded else { return (text, nil) }
        return (text, KeyboardDevTiming(
            reusedVerification: copy.reused,
            verificationMS: Int((checked - start) / .milliseconds(1)),
            loadingMS: Int((loaded - checked) / .milliseconds(1)),
            recognitionMS: Int((ContinuousClock.now - loaded) / .milliseconds(1))
        ))
    }
}
