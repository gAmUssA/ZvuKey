import Foundation

/// Whether the keyboard dictates by itself, in its own process with Hex closed (iOS 26,
/// `KeyboardLocalDictation`), so Hex needn't keep the mic warm for it: there Keep mic warm
/// defaults to Off and its row hides (`KeyboardBridge.warmDuration`). Not before iOS 26, and
/// not while the keyboard can't dictate by itself: it couldn't get its speech model
/// (`LanguageSettings.keyboardNeedsHex`), or Hex was opened for a dictation in the last
/// `recentWindow` (recorded by the keyboard, and by Hex whatever the reason), until the
/// keyboard next finishes a dictation by itself. GigaAM defaults to the app. Only an
/// explicitly enabled, installed Dev copy with enough headroom can run in the keyboard.
nonisolated struct KeyboardSelfDictation {
    enum Reason: String {
        case gigaAM
        case memory
        case speechModel
        /// Hex found Apple has no speech model for the language on this iPhone.
        case languageUnavailable
        /// The capture page lacks the microphone or Web Audio API. ZvuKey can still record.
        case webCapture
        /// Hex saw the keyboard open it for a dictation, whatever the keyboard's reason.
        case openedHex

        var availabilityNote: String {
            switch self {
            case .gigaAM: "GigaAM runs in the app"
            case .speechModel, .languageUnavailable: "speech model missing here, Dictate says so"
            case .webCapture: "keyboard microphone unavailable"
            case .memory, .openedHex: "short of memory, Dictate says so with Open ZvuKey"
            }
        }
    }

    static let handedToHexKey = "keyboard.handedDictationToHex"
    static let handedToHexAtKey = "keyboard.handedDictationToHexAt"
    /// How long one dictation the keyboard handed to Hex keeps the warm mic's default, unless
    /// the keyboard dictates by itself sooner: a week, as memory runs short with how the iPhone
    /// is used (older 4 GB models, many apps open), which comes back from one day to the next.
    static let recentWindow: TimeInterval = 7 * 24 * 60 * 60
    static let firstVersion = 26

    private let defaults: UserDefaults?

    init(defaults: UserDefaults? = KeyboardBridge.sharedDefaults) {
        self.defaults = defaults
    }

    /// Written by the keyboard as it opens Hex because it can't dictate by itself: Open Hex in
    /// the line that says why, or before iOS 26 Dictate itself.
    func recordHandedToHex(_ reason: Reason, at now: Date = Date()) {
        // A deliberate GigaAM handoff must not change the user's mic-warming defaults.
        guard reason != .gigaAM, LanguageSettings(defaults: defaults).gigaAMChoice() == nil else { return }
        defaults?.set(reason.rawValue, forKey: Self.handedToHexKey)
        defaults?.set(now.timeIntervalSince1970, forKey: Self.handedToHexAtKey)
    }

    /// Written by Hex as the keyboard opens it for a dictation, for any reason (one the keyboard
    /// didn't record, such as a dictation it couldn't start), keeping the keyboard's reason.
    func recordOpenedHex(at now: Date = Date()) {
        recordHandedToHex(handedToHex?.reason ?? .openedHex, at: now)
    }

    /// The keyboard finished a dictation by itself again.
    func clearHandedToHex() {
        guard defaults?.object(forKey: Self.handedToHexKey) != nil else { return }
        defaults?.removeObject(forKey: Self.handedToHexKey)
        defaults?.removeObject(forKey: Self.handedToHexAtKey)
    }

    var handedToHex: (reason: Reason, at: Date)? {
        guard let raw = defaults?.string(forKey: Self.handedToHexKey), let reason = Reason(rawValue: raw),
              let at = defaults?.object(forKey: Self.handedToHexAtKey) as? Double else { return nil }
        return (reason, Date(timeIntervalSince1970: at))
    }

    /// Why the keyboard can't dictate in its own process, or nil when it dictates by itself.
    /// From iOS 26, with `includeRecentHandoff` false (the keyboard's own question), only
    /// `gigaAM`, `webCapture`, `speechModel`, `languageUnavailable` or `memory`.
    func handoffReason(
        osMajorVersion: Int = ProcessInfo.processInfo.operatingSystemVersion.majorVersion,
        now: Date = Date(),
        hasMemoryToStart: Bool = true,
        includeRecentHandoff: Bool = true,
        englishOnce: Bool = false,
        tinyReady: @autoclosure () -> Bool = false,
        devReady: @autoclosure () -> Bool = false,
        devHeadroom: @autoclosure () -> Int = KeyboardDevBudget.available()
    ) -> Reason? {
        let languages = LanguageSettings(defaults: defaults)
        if !englishOnce, osMajorVersion >= Self.firstVersion, tinyReady() {
            return localBlock(hasMemoryToStart)
        }
        if !englishOnce, let choice = languages.gigaAMChoice() {
            guard choice.model == .developer, languages.keyboardDevEnabled,
                  osMajorVersion >= Self.firstVersion, devReady() else { return .gigaAM }
            return localBlock(hasMemoryToStart && devHeadroom() >= KeyboardDevBudget.start)
        }
        guard osMajorVersion >= Self.firstVersion else { return .openedHex }
        if !englishOnce, includeRecentHandoff,
           let handed = handedToHex,
           now.timeIntervalSince(handed.at) < Self.recentWindow {
            return handed.reason
        }
        if KeyboardCaptureAvailability(defaults: defaults).isUnavailable { return .webCapture }
        if !englishOnce, languages.keyboardNeedsHex(now: now) {
            return languages.keyboardLanguageUnavailable ? .languageUnavailable : .speechModel
        }
        return memoryBlock(hasMemoryToStart)
    }

    private func localBlock(_ sufficient: @autoclosure () -> Bool) -> Reason? {
        if KeyboardCaptureAvailability(defaults: defaults).isUnavailable { return .webCapture }
        return memoryBlock(sufficient())
    }

    private func memoryBlock(_ sufficient: Bool) -> Reason? {
        if !sufficient || Self.simulatesShortMemory(defaults) { return .memory }
        return nil
    }

    /// Simulator builds only: the App Group's `simulator.keyboardMemoryShort` stands in for an
    /// iPhone short of keyboard memory, which a simulator never is, for screenshots and recordings.
    static func simulatesShortMemory(_ defaults: UserDefaults?) -> Bool {
        #if targetEnvironment(simulator)
        defaults?.bool(forKey: "simulator.keyboardMemoryShort") == true
        #else
        false
        #endif
    }

    func dictatesItself(
        osMajorVersion: Int = ProcessInfo.processInfo.operatingSystemVersion.majorVersion,
        now: Date = Date()
    ) -> Bool {
        handoffReason(osMajorVersion: osMajorVersion, now: now) == nil
    }
}
