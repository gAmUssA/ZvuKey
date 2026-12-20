import Foundation

/// The capture page needs both APIs. Their presence says nothing about microphone permission.
nonisolated struct KeyboardWebCaptureCapability: Equatable, Sendable {
    let hasGetUserMedia: Bool
    let hasAudioContext: Bool

    var isUnavailable: Bool { !hasGetUserMedia || !hasAudioContext }

    static let available = KeyboardWebCaptureCapability(hasGetUserMedia: true, hasAudioContext: true)
}

/// Share the last page's capability with the app and subsequent keyboards. Every new
/// page checks again. Ignore results from a different system version.
nonisolated struct KeyboardCaptureAvailability {
    static let availableKey = "keyboard.webCaptureAvailable"
    static let checkedOnKey = "keyboard.webCaptureCheckedOn"

    private let defaults: UserDefaults?

    init(defaults: UserDefaults? = KeyboardBridge.sharedDefaults) {
        self.defaults = defaults
    }

    /// The page found WebKit's microphone or its audio missing, on this iOS version.
    var isUnavailable: Bool {
        guard defaults?.string(forKey: Self.checkedOnKey) == Self.osVersion,
              let available = defaults?.object(forKey: Self.availableKey) as? Bool
        else { return false }
        return !available
    }

    /// Keeps the page's answer for the next dictation tap and the next keyboard.
    func record(_ capability: KeyboardWebCaptureCapability, osVersion: String = Self.osVersion) {
        defaults?.set(!capability.isUnavailable, forKey: Self.availableKey)
        defaults?.set(osVersion, forKey: Self.checkedOnKey)
    }

    func forget() {
        defaults?.removeObject(forKey: Self.availableKey)
        defaults?.removeObject(forKey: Self.checkedOnKey)
    }

    /// The running system, as stamped with each verdict.
    static let osVersion: String = {
        let version = ProcessInfo.processInfo.operatingSystemVersion
        return "\(version.majorVersion).\(version.minorVersion).\(version.patchVersion)"
    }()
}
