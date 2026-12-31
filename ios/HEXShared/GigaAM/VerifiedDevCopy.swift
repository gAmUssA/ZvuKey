import Darwin
import Foundation

/// Proof for one immutable, atomically published keyboard file. Only the Dev actor retains it.
nonisolated struct VerifiedDevCopy: Sendable {
    private let file: FileIdentity
    private let publication: String?
    private let digest: String
    let reused: Bool

    init(_ url: URL, artifact: GigaAMArtifact, publication: String?, previous: Self?) throws {
        try Task.checkCancellation()
        file = try FileIdentity(url)
        guard file.bytes == artifact.bytes else { throw GigaAMError.integrity }
        self.publication = publication
        digest = artifact.sha256
        reused = publication != nil && previous?.publication == publication
            && previous?.digest == digest && previous?.file == file
        if !reused {
            try artifact.verify(url)
            try validate(url, publication: publication)
        }
    }

    func validate(_ url: URL, publication: String?) throws {
        try Task.checkCancellation()
        guard publication == self.publication, try FileIdentity(url) == file else {
            throw GigaAMError.integrity
        }
    }

    private struct FileIdentity: Equatable, Sendable {
        let path: String
        let device: dev_t
        let inode: ino_t
        let bytes: off_t
        let modificationSeconds: Int
        let modificationNanos: Int
        let changeSeconds: Int
        let changeNanos: Int

        init(_ url: URL) throws {
            var attributes = stat()
            let regular = url.isFileURL && url.withUnsafeFileSystemRepresentation { name in
                guard let name, lstat(name, &attributes) == 0 else { return false }
                return attributes.st_mode & S_IFMT == S_IFREG
            }
            guard regular else { throw GigaAMError.integrity }
            path = url.path
            device = attributes.st_dev
            inode = attributes.st_ino
            bytes = attributes.st_size
            // Keep nanoseconds. A replacement or same-size write can occur within one second.
            modificationSeconds = attributes.st_mtimespec.tv_sec
            modificationNanos = attributes.st_mtimespec.tv_nsec
            changeSeconds = attributes.st_ctimespec.tv_sec
            changeNanos = attributes.st_ctimespec.tv_nsec
        }
    }
}
