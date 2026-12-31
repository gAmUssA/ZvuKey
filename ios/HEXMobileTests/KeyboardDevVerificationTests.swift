import Foundation
@testable import HEX
import os
import Testing

struct KeyboardDevVerificationTests {
    private static let fixtures = ProcessInfo.processInfo.environment["ZVUKEY_GIGAAM_FIXTURES"]

    @Test(.enabled(if: fixtures != nil), arguments: [2, 3])
    func publicationChangeDiscardsTheTurn(changeAt: Int) async throws {
        let root = try URL(filePath: #require(Self.fixtures))
        let files = GigaAMFiles(directory: root)
        let audio = root.appending(path: "mixed.wav")
        let name = "DevReplacement.\(UUID().uuidString)"
        defer { ParakeetLoadGuard(model: name).forget() }
        let publication = OSAllocatedUnfairLock(initialState: "first")
        let decoder = KeyboardGigaAM(guardName: name) { publication.withLock { $0 } }
        let checks = OSAllocatedUnfairLock(initialState: 0)

        await #expect(throws: GigaAMError.integrity) {
            try await decoder.transcribe(audio, files: files) {
                let count = checks.withLock { value in
                    value += 1
                    return value
                }
                if count == changeAt { publication.withLock { $0 = "replacement" } }
                return Int.max
            }
        }
        #expect(decoder.canStart(files: files))
    }

    @Test
    func reuseRequiresTheSamePathPublicationAndPin() throws {
        try withModel { file, artifact in
            let first = try VerifiedDevCopy(file, artifact: artifact, publication: "one", previous: nil)
            #expect(!first.reused)
            let hit = try VerifiedDevCopy(file, artifact: artifact, publication: "one", previous: first)
            #expect(hit.reused)
            let repair = try VerifiedDevCopy(file, artifact: artifact, publication: "two", previous: hit)
            #expect(!repair.reused)
            let anonymous = try VerifiedDevCopy(file, artifact: artifact, publication: nil, previous: repair)
            #expect(!anonymous.reused)
            let next = try VerifiedDevCopy(file, artifact: artifact, publication: nil, previous: anonymous)
            #expect(!next.reused)

            let other = file.appendingPathExtension("other")
            try FileManager.default.copyItem(at: file, to: other)
            let moved = try VerifiedDevCopy(other, artifact: artifact, publication: "one", previous: hit)
            #expect(!moved.reused)
            let differentPin = GigaAMArtifact(
                source: file, bytes: artifact.bytes, sha256: String(repeating: "0", count: 64), variant: "test"
            )
            #expect(throws: GigaAMError.integrity) {
                try VerifiedDevCopy(file, artifact: differentPin, publication: "one", previous: hit)
            }
        }
    }

    @Test
    func sameSizeReplacementAndInPlaceChangesInvalidateProof() throws {
        try withModel { file, artifact in
            let initial = try VerifiedDevCopy(file, artifact: artifact, publication: "one", previous: nil)
            try Data("abc".utf8).write(to: file, options: .atomic)
            #expect(throws: GigaAMError.integrity) { try initial.validate(file, publication: "one") }
            let replacement = try VerifiedDevCopy(file, artifact: artifact, publication: "one", previous: initial)
            #expect(!replacement.reused)
            let writer = try FileHandle(forWritingTo: file)
            try writer.write(contentsOf: Data("xyz".utf8))
            try writer.close()
            #expect(throws: GigaAMError.integrity) { try replacement.validate(file, publication: "one") }
            #expect(throws: GigaAMError.integrity) {
                try VerifiedDevCopy(file, artifact: artifact, publication: "one", previous: replacement)
            }
        }
    }

    @Test
    func refusesSymlinksDirectoriesMissingFilesAndWrongSize() throws {
        try withModel { file, artifact in
            let manager = FileManager.default
            let initial = try VerifiedDevCopy(file, artifact: artifact, publication: "one", previous: nil)
            #expect(throws: GigaAMError.integrity) { try initial.validate(file, publication: nil) }
            let target = file.appendingPathExtension("target")
            try manager.moveItem(at: file, to: target)
            func reject() {
                #expect(throws: GigaAMError.integrity) {
                    try VerifiedDevCopy(file, artifact: artifact, publication: "one", previous: initial)
                }
                #expect(throws: GigaAMError.integrity) { try initial.validate(file, publication: "one") }
            }
            reject()
            try manager.createSymbolicLink(at: file, withDestinationURL: target)
            reject()
            try manager.removeItem(at: file)
            try manager.createDirectory(at: file, withIntermediateDirectories: false)
            reject()
            try manager.removeItem(at: file)
            try Data("too long".utf8).write(to: file)
            reject()
        }
    }

    @Test
    func cancellationStopsBothFreshAndCachedVerification() async throws {
        let task = Task {
            try withModel { file, artifact in
                let prior = try VerifiedDevCopy(file, artifact: artifact, publication: "one", previous: nil)
                withUnsafeCurrentTask { $0?.cancel() }
                for cached in [nil, prior] {
                    #expect(throws: CancellationError.self) {
                        try VerifiedDevCopy(file, artifact: artifact, publication: "one", previous: cached)
                    }
                }
            }
        }
        try await task.value
    }

    private func withModel(_ run: (URL, GigaAMArtifact) throws -> Void) throws {
        let root = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: false)
        defer {
            do {
                try FileManager.default.removeItem(at: root)
            } catch {
                Issue.record(error)
            }
        }
        let file = root.appending(path: "test.gguf")
        try Data("abc".utf8).write(to: file)
        let artifact = GigaAMArtifact(
            source: file, bytes: 3,
            sha256: "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad", variant: "test"
        )
        try run(file, artifact)
    }
}
