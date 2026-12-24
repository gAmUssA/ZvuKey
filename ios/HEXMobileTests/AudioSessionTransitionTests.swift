import AVFAudio
import Foundation
@testable import HEX
import Testing

@MainActor
struct AudioSessionTransitionTests {
    @Test func releaseWinsOverAnActivationThatReturnsLate() async throws {
        let transitions = AudioSessionTransitions()
        let first = Suspension()
        let release = Suspension()
        var events = [String]()
        transitions.activate {
            events.append("start")
            await first.pause()
            events.append("activated")
        } completion: { result in
            #expect(throws: CancellationError.self) { try result.get() }
            events.append("cancelled")
        }
        try await first.waitForPause()
        #expect(transitions.isActivating)
        transitions.release {
            events.append("release")
            await release.pause()
            events.append("released")
        }
        #expect(!transitions.isActivating)
        transitions.activate {
            events.append("next")
        } completion: { result in
            #expect(throws: Never.self) { try result.get() }
            events.append("ready")
        }
        #expect(events == ["start"])
        first.resume()
        try await release.waitForPause()
        #expect(events == ["start", "activated", "cancelled", "release"])
        release.resume()
        await transitions.waitUntilSettled()
        #expect(events == ["start", "activated", "cancelled", "release", "released", "next", "ready"])
        #expect(!transitions.isActivating)
    }

    @Test func supersededQueuedActivationSkipsIOAndAFailureReachesOnlyItsCaller() async {
        let transitions = AudioSessionTransitions()
        var outcomes = [String]()
        transitions.activate {
            Issue.record("Superseded activation touched the microphone")
        } completion: { result in
            #expect(throws: CancellationError.self) { try result.get() }
            outcomes.append("cancel")
        }
        transitions.activate {
            throw CocoaError(.fileWriteUnknown)
        } completion: { result in
            #expect(throws: CocoaError(.fileWriteUnknown)) { try result.get() }
            outcomes.append("error")
        }
        await transitions.waitUntilSettled()
        #expect(outcomes == ["cancel", "error"])
        #expect(!transitions.isActivating)
    }

    @Test func anInterruptedCaptureNeverFallsBackOrCreatesARecording() async throws {
        let session = DelayedSession()
        let manager = SystemAudioManager(session: session)
        let url = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString + ".wav")
        defer { try? FileManager.default.removeItem(at: url) }
        let capture = Task {
            let unexpected = try await manager.beginCapture(at: url, maxDuration: 1, microphone: .automatic)
            unexpected.stop()
            Issue.record("An interrupted activation reached the recorder")
        }
        try await session.activation.waitForPause()
        #expect(manager.isActivating)
        manager.deactivateSession()
        session.activation.resume()
        await #expect(throws: CancellationError.self) { try await capture.value }
        await manager.waitForSessionTransition()
        #expect(session.activity == [true, false])
        #expect(!manager.isActivating)
        #expect(!manager.isKeepaliveRunning)
        #expect(!FileManager.default.fileExists(atPath: url.path))
    }

    @Test func cancellingTheCallerReleasesAnActivationThatSucceedsLate() async throws {
        let session = DelayedSession(refuse: false)
        let manager = SystemAudioManager(session: session)
        let url = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString + ".wav")
        defer { try? FileManager.default.removeItem(at: url) }
        let capture = Task {
            let unexpected = try await manager.beginCapture(at: url, maxDuration: 1, microphone: .automatic)
            unexpected.stop()
            Issue.record("Cancelled caller opened the recorder")
        }
        try await session.activation.waitForPause()
        capture.cancel()
        let deadline = ContinuousClock.now.advanced(by: .seconds(5))
        while manager.isActivating, ContinuousClock.now < deadline { await Task.yield() }
        #expect(!manager.isActivating)
        session.activation.resume()
        await #expect(throws: CancellationError.self) { try await capture.value }
        await manager.waitForSessionTransition()
        #expect(session.activity == [true, false])
        #expect(!manager.isKeepaliveRunning)
        #expect(!FileManager.default.fileExists(atPath: url.path))
    }
}

@MainActor
private final class Suspension {
    private var waiting: CheckedContinuation<Void, Never>?

    func pause() async {
        await withCheckedContinuation { waiting = $0 }
    }

    func waitForPause() async throws {
        let deadline = ContinuousClock.now.advanced(by: .seconds(5))
        while waiting == nil, ContinuousClock.now < deadline {
            try Task.checkCancellation()
            await Task.yield()
        }
        try #require(waiting != nil)
    }

    func resume() {
        waiting?.resume()
        waiting = nil
    }
}

private final class DelayedSession: AudioSessionControlling {
    private let refuse: Bool

    init(refuse: Bool = true) { self.refuse = refuse }

    @MainActor let activation = Suspension()
    @MainActor var activity = [Bool]()
    let isOtherAudioPlaying = false
    var category = AVAudioSession.Category.playAndRecord
    var mode = AVAudioSession.Mode.measurement
    var categoryOptions: AVAudioSession.CategoryOptions = [.mixWithOthers]
    let microphones = [Microphone]()
    let currentInputs = [Microphone]()

    func setCategory(
        _ category: AVAudioSession.Category,
        mode: AVAudioSession.Mode,
        options: AVAudioSession.CategoryOptions
    ) throws {
        self.category = category
        self.mode = mode
        categoryOptions = options
    }

    func prefer(_: Microphone?) throws { Issue.record("Interrupted start selected a microphone") }
    func setActive(_: Bool, options _: AVAudioSession.SetActiveOptions) throws {
        Issue.record("Expected asynchronous session activation")
    }

    @MainActor func setDictationActive(_ active: Bool) async throws {
        activity.append(active)
        if active {
            await activation.pause()
            if refuse { throw NSError(domain: NSOSStatusErrorDomain, code: 560_557_684) }
        }
    }
}
