import AVFAudio
import Foundation

extension DictationController {
    /// Keep mic warm's default follows the keyboard (`KeyboardBridge.warmDuration`): read again
    /// as Hex comes back and as the keyboard opens it. Where it becomes Off, an idle warm
    /// session ends.
    func refreshWarmDuration() {
        guard !OnboardingFixture.isSnapshot else { return }
        let current = keyboardBridge.warmDuration
        guard current != warmDuration else { return }
        warmDuration = current
        guard current == .off else { return }
        cancelPendingWarmup()
        if keyboardSessionEnabled && phase == .ready {
            endWarmSession()
        }
    }

    func cancelPendingWarmup() {
        // A queued warm-up can outlive model preparation. Preserve an explicit
        // keyboard request so it can still record once with Keep mic warm off.
        if let handoff = pendingHandoff, handoff.jobID == nil { pendingHandoff = nil }
        if pendingWarmStart != nil { endWarmSession() }
    }

    func automaticallyKeepsMicWarm(isSnapshot: Bool = OnboardingFixture.isSnapshot) -> Bool {
        hasActiveScene && !isSnapshot && isModelReady
            && keyboardBridge.hasExplicitWarmDuration && !suppressedAutomaticWarmUntilForeground
            && audio.recordPermission == .granted
    }

    func automaticallyWarmIfNeeded(isSnapshot: Bool = OnboardingFixture.isSnapshot) {
        guard automaticallyKeepsMicWarm(isSnapshot: isSnapshot), phase == .ready, !warmSession.isWarm,
              pendingHandoff == nil, pendingWarmStart == nil, !audio.isActivating else { return }
        startWarmAudio { controller, error in
            guard error == nil else {
                controller.audio.deactivateSession()
                return
            }
            controller.enableWarmSessionBookkeeping()
            controller.startKeyboardSessionLoop()
            controller.publishKeyboardSnapshot()
        }
    }

    func startWarmAudio(_ finished: @escaping @MainActor (DictationController, Error?) -> Void) {
        let request = UUID()
        pendingWarmStart = request
        audio.startKeepalive { [weak self] result in
            guard let self, self.pendingWarmStart == request else { return }
            self.pendingWarmStart = nil
            switch result {
            case .success: finished(self, nil)
            case .failure(let error): finished(self, error)
            }
        }
    }

    /// The user's Turn off, distinct from expiry, interruption and failed keepalive teardown.
    func turnOffWarmSession() {
        suppressedAutomaticWarmUntilForeground = true
        endWarmSession()
    }

    /// Always visible: users can choose seamless keyboard audio with the orange mic indicator.
    var showsKeepMicWarm: Bool { true }
}
