import Foundation
#if ZVUKEY_RUMBLE_TESTS
    @testable import HEX
#endif
import KeyboardTranscribe

/// Serialize peak allocations and release the encoder before the CPU graph is built.
actor RumbleDecoder {
    static let shared = RumbleDecoder()

    func transcribe(
        _ url: URL, frames: Int64, pack: RumblePack, language: KeyboardPackLanguage,
        available: @escaping @Sendable () -> Int = { KeyboardDevBudget.available() },
        guardForLoad: @Sendable () -> ParakeetLoadGuard
    ) throws -> String {
        let guardState = guardForLoad()
        guard !guardState.lastLoadWasInterrupted else { throw RumbleError.load }
        guard let hint = RumblePack.hint(for: language) else { throw RumbleError.decode }
        let samples = try RumbleAudio.read(url, frames: frames)
        let memory = Headroom(available)
        try memory.require(RumbleBudget.load)
        guardState.begin()
        var loaded = false
        defer { guardState.end(loaded: loaded) }
        do {
            try pack.verify()
            try memory.require(RumbleBudget.load)
            let audio = try autoreleasepool { try RumbleEncoder.encode(samples, pack: pack, require: memory.require) }
            let ids = try Self.decode(audio, hint: hint, pack: pack, memory: memory)
            let vocabulary = try Data(contentsOf: pack.vocabulary)
            loaded = true
            return try RumbleVocabulary.decode(ids, vocabulary: vocabulary)
        } catch let error as RumbleError {
            if error == .integrity || error == .load { guardState.setAside() }
            throw error
        } catch is CancellationError {
            throw CancellationError()
        } catch {
            try Task.checkCancellation()
            guardState.setAside()
            throw RumbleError.load
        }
    }

    private nonisolated static func decode(
        _ audio: [Float], hint: Int32, pack: RumblePack, memory: Headroom
    ) throws -> ArraySlice<Int32> {
        try memory.require(RumbleBudget.decode)
        let mapped = try Data(contentsOf: pack.decoder, options: .alwaysMapped)
        guard mapped.count == RumblePack.decoderPin.bytes else { throw RumbleError.integrity }
        var ids = [Int32](repeating: 0, count: Int(ZK_RUMBLE_MAX_TOKENS))
        let capacity = ids.count
        let count = mapped.withUnsafeBytes { bytes in
            let pointer = Unmanaged.passUnretained(memory).toOpaque()
            return zk_rumble_decode(
                bytes.baseAddress, bytes.count, audio, audio.count, hint, &ids, capacity, pointer
            ) { context in
                guard let context else { return true }
                let memory = Unmanaged<Headroom>.fromOpaque(context).takeUnretainedValue()
                return Task.isCancelled || memory.available() < RumbleBudget.reserve
            }
        }
        try memory.require(RumbleBudget.reserve)
        guard (0..<capacity).contains(Int(count)) else { throw RumbleError.decode }
        return ids.prefix(Int(count))
    }

    private nonisolated final class Headroom: Sendable {
        let available: @Sendable () -> Int

        init(_ available: @escaping @Sendable () -> Int) { self.available = available }

        func require(_ bytes: Int) throws {
            try Task.checkCancellation()
            guard available() >= bytes else { throw RumbleError.memory }
        }
    }
}
