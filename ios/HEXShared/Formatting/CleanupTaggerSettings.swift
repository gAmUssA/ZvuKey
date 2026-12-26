import Foundation

/// Settings › Dictation › Clean up what I say, stored in the shared App Group.
///
/// On by default: in the app (`HEXMobile`), English dictations run through the on-device
/// schema-3 `CleanupTaggerV3.1` model and pure safety kernel; in both the app and the keyboard
/// extension (`HEXKeyboard`), Spanish, German, and Norwegian run deterministic `SpokenCleanupRules`
/// without loading any Core ML model in the keyboard extension.
nonisolated struct CleanupTaggerSettings: Sendable {
    static let enabledKey = "experiments.cleanupTagger"

    private nonisolated(unsafe) let defaults: UserDefaults?

    init(defaults: UserDefaults? = KeyboardBridge.sharedDefaults) {
        self.defaults = defaults
    }

    var isEnabled: Bool {
        get { defaults?.object(forKey: Self.enabledKey) as? Bool ?? true }
        nonmutating set { defaults?.set(newValue, forKey: Self.enabledKey) }
    }
}