import AVFAudio
import Foundation
import Observation

/// Only the foreground test sheet owns a replay. The recorder's temporary file is deleted as usual.
@MainActor @Observable
final class DictationTest: NSObject, AVAudioPlayerDelegate {
    enum Playback {
        case ready, playing, paused, unavailable
    }

    private(set) var result: DictationResult?
    private(set) var playback = Playback.unavailable
    @ObservationIgnored private var player: AVAudioPlayer?
    @ObservationIgnored private var pendingPlay: Task<Void, Never>?
    @ObservationIgnored private var releaseAudio: (() -> Void)?

    @concurrent
    static func readClip(_ url: URL) async -> Data? {
        guard !Task.isCancelled else { return nil }
        // One minute of 16-bit mono PCM plus the WAV header fits under 2 MiB.
        let limit = 2 * 1024 * 1024
        let clip = Result { () throws -> Data in
            let file = try FileHandle(forReadingFrom: url)
            let data = try file.read(upToCount: limit + 1) ?? Data()
            try file.close()
            return data
        }
        guard case let .success(data) = clip, !data.isEmpty, data.count <= limit else { return nil }
        return data
    }

    func complete(text: String, raw: String, stats: DictationStats, clip: Data?) {
        clear()
        guard !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
        let heard = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        result = DictationResult(
            text: text, stats: stats, beforeFormatting: heard.isEmpty || heard == text ? nil : heard
        )
        guard let clip, case let .success(audio) = Result(catching: { try AVAudioPlayer(data: clip) }),
              audio.duration > 0 else { return }
        player = audio
        audio.delegate = self
        playback = .ready
    }

    func togglePlayback(using controller: DictationController) {
        guard let player, controller.activeTest === self, !controller.isInBackground, pendingPlay == nil else { return }
        if playback == .playing {
            player.pause()
            update(.paused)
            return
        }
        // A queued microphone release could silence a replay that starts before it finishes.
        pendingPlay = Task { [weak self, weak controller] in
            await controller?.audio.waitForSessionTransition()
            guard let self, !Task.isCancelled else { return }
            pendingPlay = nil
            guard let controller, controller.activeTest === self, !controller.isInBackground else { return }
            play(using: controller)
        }
    }

    private func play(using controller: DictationController) {
        guard let player else { return }
        releaseAudio = { [weak controller] in
            guard let controller, !controller.keyboardSessionEnabled else { return }
            controller.audio.deactivateSession()
        }
        if player.play() {
            playback = .playing
        } else {
            update(.unavailable)
        }
    }

    func stopPlayback() {
        pendingPlay?.cancel()
        pendingPlay = nil
        guard playback == .playing || playback == .paused else { return }
        player?.stop()
        player?.currentTime = 0
        update(.ready)
    }

    func clear() {
        player?.delegate = nil
        stopPlayback()
        player = nil
        playback = .unavailable
        result = nil
    }

    private func update(_ state: Playback) {
        playback = state
        releaseAudio?()
        releaseAudio = nil
    }

    nonisolated func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        finished(ObjectIdentifier(player), success: flag)
    }

    nonisolated func audioPlayerDecodeErrorDidOccur(_ player: AVAudioPlayer, error _: Error?) {
        finished(ObjectIdentifier(player), success: false)
    }

    private nonisolated func finished(_ id: ObjectIdentifier, success: Bool) {
        Task { @MainActor [weak self] in
            guard let self, let player, ObjectIdentifier(player) == id else { return }
            player.currentTime = 0
            update(success ? .ready : .unavailable)
        }
    }
}

extension DictationController {
    var canTestDictation: Bool {
        guard isModelReady, !isInBackground, pendingHandoff == nil else { return false }
        switch phase {
        case .ready, .failed: return true
        default: return false
        }
    }

    func startTest(_ test: DictationTest) {
        guard canTestDictation else { return }
        startRecording()
        activeTest = test
    }

    func closeTest(_ test: DictationTest) {
        guard activeTest === test else { return }
        test.clear()
        activeTest = nil
        switch capture {
        case .opening, .recording, .transcribing: cancelCurrentJob()
        case .failed:
            transition(capture: .idle)
            publishKeyboardSnapshot()
        case .idle: break
        }
    }
}
