import Foundation

extension KeyboardParakeetSettings {
    nonisolated func recordKeyboardLoad(multilingual: Bool, compact: Bool) {
        setKeyboardState(.ready, multilingual: multilingual)
        // Only the standard encoder can authorize retiring the previous speech model.
        if !compact { setLoadedOnce(true, multilingual: multilingual) }
    }
}

/// Only projects with the patched FluidAudio package include this versioned notice.
nonisolated enum CompactUltraModel {
    static let included = Bundle.main.url(forResource: "CompactUltra-v1", withExtension: "txt") != nil
    static let folder = "compact-ultra-v1"
    static let encoderName = "Folded.mlmodelc"
    static let complete = ".verified-v1"
    static let digest = "f2199308c829b36e32779ef8d5ff53ead143d702db99f00f8ba2689809bda815"

    static func directory(in root: URL = SpeechModelStore.root) -> URL {
        root.appendingPathComponent(folder, isDirectory: true)
    }

    static func installedEncoder(in root: URL = SpeechModelStore.root) -> URL? {
        let folder = directory(in: root)
        let model = folder.appendingPathComponent(encoderName, isDirectory: true)
        let receipt = folder.appendingPathComponent(complete)
        guard let info = try? receipt.resourceValues(forKeys: [.fileSizeKey, .isRegularFileKey]),
              info.isRegularFile == true, info.fileSize == digest.utf8.count,
              (try? Data(contentsOf: receipt)) == Data(digest.utf8),
              FileManager.default.fileExists(atPath: model.appendingPathComponent("coremldata.bin").path)
        else { return nil }
        return model
    }
}

/// Preferences are independent of V2, standard Ultra, English only and the app microphone.
nonisolated struct CompactUltraSettings {
    static let key = "experiments.compactUltra.v1"
    let defaults: UserDefaults?

    init(defaults: UserDefaults? = KeyboardBridge.sharedDefaults) {
        self.defaults = defaults
    }

    var isEnabled: Bool {
        get { defaults?.bool(forKey: Self.key) == true }
        nonmutating set {
            guard newValue != isEnabled else { return }
            defaults?.set(newValue, forKey: Self.key)
            KeyboardParakeetSettings(defaults: defaults).setKeyboardState(nil)
        }
    }

    /// The keyboard and Settings must agree even when the ordinary 131 MiB plan declines Ultra.
    @MainActor func encoder(
        for plan: KeyboardParakeetPlan,
        included: Bool = CompactUltraModel.included,
        root: URL = SpeechModelStore.root
    ) -> URL? {
        guard #available(iOS 26.0, *), included, isEnabled, plan.compactUltraLanguage != nil,
              LanguageSettings(defaults: defaults).gigaAMChoice() == nil,
              !CohereNanoSettings(defaults: defaults).isEnabled, !AstraDictation(defaults: defaults).isEnabled
        else { return nil }
        return CompactUltraModel.installedEncoder(in: root)
    }
}
