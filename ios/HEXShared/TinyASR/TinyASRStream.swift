import Foundation
import os

/// Frame counts coalesce while inference is busy. The existing PCM file retains every sample.
final nonisolated class TinyASRStream: Sendable {
    private struct Source: Sendable {
        let recording: URL
        let pack: TinyASRPack
        let language: KeyboardPackLanguage
    }

    private struct Update: Sendable {
        let frames: Int64
        let final: Bool
    }

    private static let busy = OSAllocatedUnfairLock(initialState: false)
    private let input: AsyncStream<Update>.Continuation
    private let worker: Task<String, Error>
    private let warned = OSAllocatedUnfairLock(initialState: false)

    init(
        recording: URL, pack: TinyASRPack, language: KeyboardPackLanguage,
        available: @escaping @Sendable () -> Int = KeyboardDevBudget.available,
        guardForLoad: @escaping @Sendable () -> ParakeetLoadGuard? = { nil }
    ) {
        let (updates, continuation) = AsyncStream<Update>.makeStream(bufferingPolicy: .bufferingNewest(1))
        input = continuation
        let source = Source(recording: recording, pack: pack, language: language)
        worker = Task.detached(priority: .userInitiated) {
            try await Self.decode(updates, source: source, available: available, guardForLoad: guardForLoad)
        }
    }

    deinit { cancel() }

    func written(_ frames: Int64) {
        input.yield(Update(frames: frames, final: false))
    }

    func cancel() {
        worker.cancel()
        input.finish()
    }

    func memoryWarning() {
        warned.withLock { $0 = true }
        cancel()
    }

    func finish(frames: Int64) async throws -> String {
        input.yield(Update(frames: frames, final: true))
        input.finish()
        return try await withTaskCancellationHandler {
            let output = await worker.result
            try Task.checkCancellation()
            guard !warned.withLock({ $0 }) else { throw TinyASRError.memory }
            return try output.get()
        } onCancel: {
            self.cancel()
        }
    }

    private static func decode(
        _ updates: AsyncStream<Update>, source: Source,
        available: @Sendable () -> Int, guardForLoad: @Sendable () -> ParakeetLoadGuard?
    ) async throws -> String {
        var reader: Reader?
        defer {
            if reader != nil {
                reader = nil
                busy.withLock { $0 = false }
            }
        }
        for await update in updates {
            try Task.checkCancellation()
            guard update.frames > 0, update.frames <= Int64(KeyboardParakeetBudget.longestAudio * 16000)
            else { throw TinyASRError.duration }
            if reader == nil {
                guard update.final || update.frames >= TinyASRSession.chunkFrames else { continue }
                let acquired = busy.withLock { value in
                    guard !value else { return false }
                    value = true
                    return true
                }
                guard acquired else { throw TinyASRError.busy }
                do {
                    reader = try Reader(source: source, available: available(), load: guardForLoad())
                } catch {
                    busy.withLock { $0 = false }
                    throw error
                }
            }
            guard let reader else { throw TinyASRError.decode }
            try reader.consume(update, available: available)
            if update.final { return try reader.finish(available: available()) }
        }
        throw CancellationError()
    }

    private final class Reader {
        let audio: FileHandle
        let decoder: TinyASRSession
        private var read: Int64 = 0

        init(source: Source, available: Int, load: ParakeetLoadGuard?) throws {
            // The measured 19 MiB rise includes inference. Leave room for the capture UI during load.
            guard available >= 28 << 20 else { throw TinyASRError.memory }
            guard load?.lastLoadWasInterrupted != true else { throw TinyASRError.load }
            audio = try FileHandle(forReadingFrom: source.recording)
            try audio.seek(toOffset: UInt64(KeyboardPCMFile.wavHeaderBytes))
            load?.begin()
            do {
                decoder = try TinyASRSession(pack: source.pack, language: source.language)
                load?.end(loaded: true)
            } catch {
                load?.end(loaded: false)
                if error is TinyASRError { load?.setAside() }
                throw error
            }
        }

        func consume(_ update: Update, available: () -> Int) throws {
            guard update.frames >= read else { throw TinyASRError.decode }
            let block = Int64(TinyASRSession.chunkFrames)
            while update.frames - read >= block || (update.final && read < update.frames) {
                try Task.checkCancellation()
                guard available() >= 12 << 20 else { throw TinyASRError.memory }
                let count = Int(min(block, update.frames - read))
                try autoreleasepool {
                    guard let data = try audio.read(upToCount: count * 2) else { throw TinyASRError.decode }
                    try decoder.push(data, frames: count)
                }
                read += Int64(count)
            }
        }

        func finish(available: Int) throws -> String {
            try Task.checkCancellation()
            guard available >= 12 << 20 else { throw TinyASRError.memory }
            guard try audio.seekToEnd() == UInt64(KeyboardPCMFile.wavHeaderBytes) + UInt64(read) * 2
            else { throw TinyASRError.decode }
            try audio.close()
            return try decoder.finish()
        }
    }
}
