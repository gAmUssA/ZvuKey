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
    private let loadGuard: @Sendable () -> ParakeetLoadGuard

    // A fresh verified copy, like a new build, gets another chance.
    init(
        guardName: String = "keyboardGigaAMDev",
        copyID: @escaping @Sendable () -> String? = { LanguageSettings().keyboardDevCopy }
    ) {
        let build = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? ""
        loadGuard = { ParakeetLoadGuard(model: guardName, build: build + "/" + (copyID() ?? "")) }
        loadGuard().noteLaunch()
    }

    nonisolated func canStart(
        available: Int = KeyboardDevBudget.available(),
        files: @autoclosure () -> GigaAMFiles? = .keyboard
    ) -> Bool {
        available >= KeyboardDevBudget.start && hasCopy(files: files())
    }

    nonisolated func hasCopy(files: GigaAMFiles? = .keyboard) -> Bool {
        guard !loadGuard().lastLoadWasInterrupted, let files else { return false }
        return GigaAMModel.developer.artifact.hasExpectedSize(files.file(.developer))
    }

    func transcribe(
        _ audio: URL,
        files: GigaAMFiles,
        available: @Sendable () -> Int = KeyboardDevBudget.available
    ) throws -> String {
        try Task.checkCancellation()
        let state = loadGuard()
        guard !state.lastLoadWasInterrupted else { throw GigaAMError.load }
        var completed = false
        state.begin()
        defer { state.end(loaded: completed) }
        do {
            let text = try decode(audio, path: files.file(.developer), available: available)
            completed = true
            return text
        } catch let error as GigaAMError {
            // If the failure came after capture, avoid losing another phrase.
            // A silent or undecodable recording is not a model failure.
            switch error {
            case .insufficientMemory, .load, .integrity: state.setAside()
            case .download, .decode, .noSpeech, .audibleEmpty: break
            }
            throw error
        }
    }

    private func decode(_ audio: URL, path: URL, available: () -> Int) throws -> String {
        guard available() >= KeyboardDevBudget.load else { throw GigaAMError.insufficientMemory }
        let artifact = GigaAMModel.developer.artifact
        try artifact.verify(path)
        try Task.checkCancellation()
        guard available() >= KeyboardDevBudget.load else { throw GigaAMError.insufficientMemory }
        let decoder = try GigaAMDecoder(path: path, variant: artifact.variant)
        return try KeyboardDevAudio.transcribe(audio) { samples in
            guard available() >= KeyboardDevBudget.decode else { throw GigaAMError.insufficientMemory }
            return try decoder.recognize(samples)
        }
    }
}
