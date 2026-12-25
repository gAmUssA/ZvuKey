/// The extension alone can opt into this narrower plan. Leave the app download,
/// model notice, physical RAM check and the ordinary Ultra/V2 budget unchanged.
extension KeyboardParakeetPlan {
    nonisolated var compactUltraLanguage: String? {
        guard case .multilingual(let language, downloaded: true, fitsKeyboardLimit: _) = self else {
            return nil
        }
        return language
    }
}

nonisolated enum CompactUltraBudget {
    private static let mib = KeyboardParakeetBudget.megabyte
    static let reserve = 12 * mib
    static let captureReserve = 18 * mib

    /// Unknown headroom is a reason to take the ordinary fallback.
    static func canLoad(_ available: Int) -> Bool { available >= 48 * mib }

    /// Leave room for a fresh WebKit page (32 MiB) and the fork's typing caches.
    static func canRetain(_ available: Int) -> Bool { available >= 40 * mib }

    static func accepts(_ seconds: Double) -> Bool {
        seconds > 0 && seconds <= KeyboardParakeetBudget.longestAudio
    }

    /// Reserve room for frame alignment and frontend context at the right edge.
    static func needsWindows(_ seconds: Double) -> Bool { seconds > 4.8 }
}
