import Foundation

/// Model acquisition belongs to the app. No cookies, credentials, content or shared cache.
nonisolated enum ModelDownload {
    static func fetch(
        source: URL, size: Int64, cellular: Bool, progress: @escaping @Sendable (Double) -> Void,
        install: @Sendable (URL) throws -> Void
    ) async throws {
        try Task.checkCancellation()
        guard source.scheme == "https", size > 0 else { throw URLError(.badURL) }
        let config = URLSessionConfiguration.ephemeral
        config.urlCredentialStorage = nil
        config.httpCookieStorage = nil
        config.urlCache = nil
        config.allowsCellularAccess = cellular
        config.allowsExpensiveNetworkAccess = cellular
        config.allowsConstrainedNetworkAccess = cellular
        config.timeoutIntervalForResource = 60 * 60
        let session = URLSession(configuration: config)
        defer { session.invalidateAndCancel() }
        let observer = DownloadObserver(size: size, progress: progress)
        let (temporary, response) = try await session.download(from: source, delegate: observer)
        defer { try? FileManager.default.removeItem(at: temporary) }
        try Task.checkCancellation()
        guard let http = response as? HTTPURLResponse, http.statusCode == 200, http.url?.scheme == "https" else {
            throw URLError(.badServerResponse)
        }
        progress(1)
        try install(temporary)
    }

    private final class DownloadObserver: NSObject, URLSessionDownloadDelegate {
        let size: Int64
        let progress: @Sendable (Double) -> Void

        init(size: Int64, progress: @escaping @Sendable (Double) -> Void) {
            self.size = size
            self.progress = progress
        }

        func urlSession(_ session: URLSession, downloadTask: URLSessionDownloadTask, didFinishDownloadingTo url: URL) {
            // The async download call owns the temporary file.
        }

        func urlSession(
            _ session: URLSession, downloadTask: URLSessionDownloadTask, didWriteData bytesWritten: Int64,
            totalBytesWritten: Int64, totalBytesExpectedToWrite: Int64
        ) {
            guard totalBytesWritten <= size else {
                downloadTask.cancel()
                return
            }
            let percent = totalBytesWritten * 100 / size
            if percent > (totalBytesWritten - bytesWritten) * 100 / size {
                progress(Double(percent) / 100)
            }
        }
    }
}
