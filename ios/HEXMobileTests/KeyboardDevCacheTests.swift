import Foundation
@testable import HEX
import os
import Testing

struct KeyboardDevCacheTests {
    private static let fixtures = ProcessInfo.processInfo.environment["ZVUKEY_GIGAAM_FIXTURES"]

    @Test(.enabled(if: fixtures != nil))
    func sameModelNewPublicationAndFreshActor() async throws {
        let root = try URL(filePath: #require(Self.fixtures))
        let files = GigaAMFiles(directory: root)
        let audio = root.appending(path: "mixed.wav")
        let name = "DevTurns.\(UUID().uuidString)"
        defer { ParakeetLoadGuard(model: name).forget() }
        let publication = OSAllocatedUnfairLock(initialState: "first")
        let decoder = KeyboardGigaAM(guardName: name) { publication.withLock { $0 } }

        let first = try await decoder.transcribe(audio, files: files, measure: true)
        #expect(first.timing?.reusedVerification == false)
        #expect(!first.text.isEmpty)
        let next = try await decoder.transcribe(audio, files: files, measure: true)
        #expect(next.timing?.reusedVerification == true)
        #expect(next.text == first.text)
        let privateTurn = try await decoder.transcribe(audio, files: files, measure: false)
        #expect(privateTurn.timing == nil)
        #expect(privateTurn.text == first.text)

        publication.withLock { $0 = "repaired" }
        let repaired = try await decoder.transcribe(audio, files: files, measure: true)
        #expect(repaired.timing?.reusedVerification == false)
        #expect(repaired.text == first.text)
        let restarted = KeyboardGigaAM(guardName: name) { publication.withLock { $0 } }
        let fresh = try await restarted.transcribe(audio, files: files, measure: true)
        #expect(fresh.timing?.reusedVerification == false)
    }

    @Test(.enabled(if: fixtures != nil))
    func replacementAndRemovalInvalidateAnActualHit() async throws {
        let root = try URL(filePath: #require(Self.fixtures))
        let source = GigaAMFiles(directory: root)
        let audio = root.appending(path: "mixed.wav")
        let name = "DevCorruption.\(UUID().uuidString)"
        let files = GigaAMFiles(directory: FileManager.default.temporaryDirectory.appending(path: name))
        try files.publishDeveloper(from: source)
        defer {
            ParakeetLoadGuard(model: name).forget()
            do {
                try FileManager.default.removeItem(at: files.directory)
            } catch {
                Issue.record(error)
            }
        }
        let publication = OSAllocatedUnfairLock(initialState: "initial")
        let decoder = KeyboardGigaAM(guardName: name) { publication.withLock { $0 } }
        _ = try await decoder.transcribe(audio, files: files)
        let reused = try await decoder.transcribe(audio, files: files, measure: true)
        #expect(reused.timing?.reusedVerification == true)
        try files.publishDeveloper(from: source)
        let replaced = try await decoder.transcribe(audio, files: files, measure: true)
        #expect(replaced.timing?.reusedVerification == false)
        try files.remove(.developer)
        await #expect(throws: GigaAMError.integrity) { try await decoder.transcribe(audio, files: files) }
        try files.publishDeveloper(from: source)
        #expect(!decoder.canStart(files: files))
        publication.withLock { $0 = "fresh" }
        #expect(decoder.canStart(files: files))
        let repaired = try await decoder.transcribe(audio, files: files, measure: true)
        #expect(repaired.timing?.reusedVerification == false)

        let writer = try FileHandle(forWritingTo: files.file(.developer))
        try writer.write(contentsOf: Data([0]))
        try writer.close()
        #expect(decoder.canStart(files: files))
        await #expect(throws: GigaAMError.integrity) { try await decoder.transcribe(audio, files: files) }
        #expect(!decoder.canStart(files: files))
        try GigaAMModel.developer.artifact.verify(source.file(.developer))
    }

    @Test(.enabled(if: fixtures != nil), arguments: [1, 2, 3])
    func cacheHitStillHonorsMemoryChecks(drop: Int) async throws {
        let root = try URL(filePath: #require(Self.fixtures))
        let files = GigaAMFiles(directory: root)
        let audio = root.appending(path: "mixed.wav")
        let name = "DevBudget.\(UUID().uuidString)"
        defer { ParakeetLoadGuard(model: name).forget() }
        let decoder = KeyboardGigaAM(guardName: name, copyID: { "one" })
        _ = try await decoder.transcribe(audio, files: files)
        let checks = OSAllocatedUnfairLock(initialState: 0)
        await #expect(throws: GigaAMError.insufficientMemory) {
            try await decoder.transcribe(audio, files: files) {
                checks.withLock { value in
                    value += 1
                    let limit = value < 3 ? 40 << 20 : 32 << 20
                    return value == drop ? limit - 1 : limit
                }
            }
        }
        #expect(!decoder.canStart(files: files))
    }

    @Test(.enabled(if: fixtures != nil))
    func interruptedTurnCannotAuthorizeTheNextLoad() async throws {
        let root = try URL(filePath: #require(Self.fixtures))
        let files = GigaAMFiles(directory: root)
        let audio = root.appending(path: "mixed.wav")
        let name = "DevCancel.\(UUID().uuidString)"
        defer { ParakeetLoadGuard(model: name).forget() }
        let decoder = KeyboardGigaAM(guardName: name, copyID: { "first" })
        let checks = OSAllocatedUnfairLock(initialState: 0)
        let interrupted = Task {
            try await decoder.transcribe(audio, files: files) {
                checks.withLock { value in
                    value += 1
                    if value == 2 { withUnsafeCurrentTask { $0?.cancel() } }
                    return Int.max
                }
            }
        }
        await #expect(throws: CancellationError.self) { try await interrupted.value }
        #expect(decoder.canStart(files: files))
        let next = try await decoder.transcribe(audio, files: files, measure: true)
        #expect(next.timing?.reusedVerification == false)
    }
}
