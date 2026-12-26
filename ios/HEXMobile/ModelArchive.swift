import Foundation

/// The ways a model's zip can be refused, as each installer names them.
nonisolated protocol ModelArchiveFailure: Error {
    static func badStatus(_ status: Int) -> Self
    static func sizeMismatch(got: Int64, expected: Int64) -> Self
    static var checksumMismatch: Self { get }
}

/// A model release's zip: downloaded to a resumable `.partial`, then checked for its exact size
/// and SHA-256 before anything in it is read.
nonisolated struct ModelArchive<Failure: ModelArchiveFailure>: Sendable {
    let source: URL
    let bytes: Int64
    let sha256: String

    /// Has `fetch` write the zip to `partial`, and deletes one that isn't the release's.
    func install(to partial: URL, fetch: (URL) async throws -> Void) async throws {
        let fm = FileManager.default
        if let size = CleanupV3ModelStore.fileSize(of: partial), size > bytes {
            try? fm.removeItem(at: partial)
        }
        try await fetch(partial)
        try Task.checkCancellation()
        do {
            try verify(partial)
        } catch {
            try? fm.removeItem(at: partial)
            throw error
        }
    }

    private func verify(_ file: URL) throws {
        let got = CleanupV3ModelStore.fileSize(of: file) ?? 0
        guard got == bytes else { throw Failure.sizeMismatch(got: got, expected: bytes) }
        guard try ModelFilePin.digest(of: file) == sha256 else { throw Failure.checksumMismatch }
    }

    /// Downloads to `partial` from where an earlier try stopped. `progress`: the bytes there so far.
    func fetch(
        to partial: URL,
        session: URLSession = .shared,
        progress: @escaping @Sendable (Int64) -> Void = { _ in }
    ) async throws {
        let offset = CleanupV3ModelStore.fileSize(of: partial) ?? 0
        guard offset < bytes else {
            progress(bytes)
            return
        }
        var request = URLRequest(url: source)
        if offset > 0 {
            request.setValue("bytes=\(offset)-", forHTTPHeaderField: "Range")
        }
        let expected = bytes
        let writer = ModelArchiveWriter(
            url: partial, offset: offset, expected: expected, progress: progress,
            badStatus: { Failure.badStatus($0) },
            tooLong: { Failure.sizeMismatch(got: $0, expected: expected) }
        )
        try await writer.run(request, session: session)
    }
}

/// Writes a download to its `.partial` as it arrives, never past the size the release names.
private nonisolated final class ModelArchiveWriter: NSObject, URLSessionDataDelegate, @unchecked Sendable {
    private let lock = NSLock()
    private let url: URL
    private let offset: Int64
    private let expected: Int64
    private let progress: @Sendable (Int64) -> Void
    private let badStatus: @Sendable (Int) -> any Error
    private let tooLong: @Sendable (Int64) -> any Error
    private var handle: FileHandle?
    private var written: Int64 = 0
    private var lastReported: Int64 = 0
    private var failure: Error?
    private var continuation: CheckedContinuation<Void, Error>?

    init(
        url: URL, offset: Int64, expected: Int64,
        progress: @escaping @Sendable (Int64) -> Void,
        badStatus: @escaping @Sendable (Int) -> any Error,
        tooLong: @escaping @Sendable (Int64) -> any Error
    ) {
        self.url = url
        self.offset = offset
        self.expected = expected
        self.progress = progress
        self.badStatus = badStatus
        self.tooLong = tooLong
        if !FileManager.default.fileExists(atPath: url.path) {
            FileManager.default.createFile(atPath: url.path, contents: nil)
        }
    }

    func run(_ request: URLRequest, session: URLSession) async throws {
        let task = session.dataTask(with: request)
        task.delegate = self
        try await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
                lock.withLock { self.continuation = continuation }
                task.resume()
            }
        } onCancel: {
            task.cancel()
        }
    }

    func urlSession(
        _ session: URLSession,
        dataTask: URLSessionDataTask,
        didReceive response: URLResponse,
        completionHandler: @escaping @Sendable (URLSession.ResponseDisposition) -> Void
    ) {
        // A file URL (the simulator's override) has no status: it is the whole file.
        let status = (response as? HTTPURLResponse)?.statusCode ?? (response.url?.isFileURL == true ? 200 : 0)
        let start: Int64? = lock.withLock {
            guard status == 200 || status == 206, let handle = try? FileHandle(forWritingTo: url) else {
                failure = badStatus(status)
                return nil
            }
            let start = status == 206 ? offset : 0
            try? handle.truncate(atOffset: UInt64(start))
            _ = try? handle.seekToEnd()
            written = start
            lastReported = start
            self.handle = handle
            return start
        }
        if let start, start > 0 { progress(start) }
        completionHandler(start == nil ? .cancel : .allow)
    }

    func urlSession(_ session: URLSession, dataTask: URLSessionDataTask, didReceive data: Data) {
        let report: Int64? = lock.withLock {
            guard let handle else { return nil }
            let next = written + Int64(data.count)
            guard next <= expected else {
                failure = tooLong(next)
                dataTask.cancel()
                return nil
            }
            do {
                try handle.write(contentsOf: data)
            } catch {
                failure = error
                dataTask.cancel()
                return nil
            }
            written = next
            guard written - lastReported >= max(1, expected / 200) || written == expected else { return nil }
            lastReported = written
            return written
        }
        if let report { progress(report) }
    }

    func urlSession(_ session: URLSession, task: URLSessionTask, didCompleteWithError error: Error?) {
        let (continuation, result): (CheckedContinuation<Void, Error>?, Error?) = lock.withLock {
            try? handle?.close()
            handle = nil
            let continuation = self.continuation
            self.continuation = nil
            return (continuation, failure ?? error)
        }
        if let result {
            continuation?.resume(throwing: result)
        } else {
            continuation?.resume()
        }
    }
}
