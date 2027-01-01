import Foundation
import OSLog
import Synchronization

/// Model acquisition belongs to the app. No cookies, credentials, content or shared cache.
nonisolated enum ModelDownload {
    static func networkMessage(for error: Error, cellular: Bool = false) -> String? {
        guard let error = error as? URLError else { return nil }
        if error.code == .timedOut {
            return String(localized: "Download timed out. Check your connection and try again.")
        }
        if error.networkUnavailableReason != nil || error.code == .dataNotAllowed {
            if cellular {
                return String(
                    localized: "Check that ZvuKey can use mobile data in iPhone Settings, or switch to Wi-Fi."
                )
            }
            return String(localized: "This network limits downloads. Try another Wi-Fi network or allow mobile data.")
        }
        switch error.code {
        case .notConnectedToInternet, .networkConnectionLost, .cannotConnectToHost, .cannotFindHost:
            return String(localized: "Download interrupted. Check your connection and try again.")
        default:
            return nil
        }
    }

    static func fetch(
        source: URL, size: Int64, cellular: Bool, configuration config: URLSessionConfiguration = .ephemeral,
        progress: @escaping @Sendable (Double) -> Void,
        install: @Sendable (URL) throws -> Void
    ) async throws {
        try Task.checkCancellation()
        guard source.scheme == "https", size > 0 else { throw URLError(.badURL) }
        config.urlCredentialStorage = nil
        config.httpCookieStorage = nil
        config.urlCache = nil
        config.allowsCellularAccess = cellular
        config.allowsExpensiveNetworkAccess = cellular
        config.allowsConstrainedNetworkAccess = cellular
        config.timeoutIntervalForRequest = 60
        config.timeoutIntervalForResource = 60 * 60

        let file = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { discard(file) }
        let active = Mutex<URLSessionDownloadTask?>(nil)
        try await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { (completion: CheckedContinuation<Void, Error>) in
                // The async download convenience API skips didWriteData on iOS.
                let observer = DownloadObserver(file: file, size: size, progress: progress, completion: completion)
                let session = URLSession(configuration: config, delegate: observer, delegateQueue: nil)
                let task = session.downloadTask(with: source)
                active.withLock { $0 = task }
                if Task.isCancelled { task.cancel() } else { task.resume() }
                session.finishTasksAndInvalidate()
            }
        } onCancel: {
            let task = active.withLock { $0 }
            task?.cancel()
        }
        try Task.checkCancellation()
        progress(1)
        try install(file)
    }

    private static func discard(_ file: URL) {
        do {
            try FileManager.default.removeItem(at: file)
        } catch CocoaError.fileNoSuchFile {
            // The installer can move the file into place.
        } catch {
            Logger(subsystem: "io.gamov.zvukey", category: "models").error("Could not remove temporary model file")
        }
    }

    private final class DownloadObserver: NSObject, URLSessionDownloadDelegate {
        let file: URL
        let size: Int64
        let progress: @Sendable (Double) -> Void
        let completion: CheckedContinuation<Void, Error>
        let received = Mutex<Result<Void, Error>?>(nil)
        let lastUpdate = Mutex<ContinuousClock.Instant?>(nil)

        init(
            file: URL, size: Int64, progress: @escaping @Sendable (Double) -> Void,
            completion: CheckedContinuation<Void, Error>
        ) {
            self.file = file
            self.size = size
            self.progress = progress
            self.completion = completion
        }

        func urlSession(
            _: URLSession, task _: URLSessionTask, willPerformHTTPRedirection _: HTTPURLResponse,
            newRequest request: URLRequest, completionHandler: @escaping @Sendable (URLRequest?) -> Void
        ) {
            completionHandler(request.url?.scheme == "https" ? request : nil)
        }

        func urlSession(
            _: URLSession, downloadTask: URLSessionDownloadTask, didWriteData _: Int64,
            totalBytesWritten: Int64, totalBytesExpectedToWrite: Int64
        ) {
            guard totalBytesWritten <= size, totalBytesExpectedToWrite <= size else {
                received.withLock { $0 = .failure(URLError(.dataLengthExceedsMaximum)) }
                downloadTask.cancel()
                return
            }
            guard totalBytesWritten > 0, totalBytesWritten < size else { return }
            let now = ContinuousClock.now
            let report = lastUpdate.withLock { previous in
                if let previous, now - previous < .milliseconds(200) { return false }
                previous = now
                return true
            }
            if report { progress(Double(totalBytesWritten) / Double(size)) }
        }

        func urlSession(_: URLSession, downloadTask: URLSessionDownloadTask, didFinishDownloadingTo url: URL) {
            // URLSession removes its file as soon as this callback returns. Verification
            // stays on the caller's task so Cancel also stops hashing and unpacking.
            let outcome = Result {
                guard let response = downloadTask.response as? HTTPURLResponse,
                      response.statusCode == 200, response.url?.scheme == "https"
                else {
                    throw URLError(.badServerResponse)
                }
                guard let actual = try url.resourceValues(forKeys: [.fileSizeKey]).fileSize,
                      Int64(actual) == size else { throw URLError(.cannotDecodeContentData) }
                try FileManager.default.moveItem(at: url, to: file)
            }
            received.withLock { if $0 == nil { $0 = outcome } }
        }

        func urlSession(_: URLSession, task _: URLSessionTask, didCompleteWithError error: Error?) {
            let outcome = received.withLock { $0 }
            if case let .failure(failure) = outcome {
                completion.resume(throwing: failure)
            } else if let error {
                completion.resume(throwing: error)
            } else {
                completion.resume(with: outcome ?? .failure(URLError(.badServerResponse)))
            }
        }
    }
}
