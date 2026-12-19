import Foundation
import Observation

/// An explicit, foreground download. Never forward cookies, authorization or speech data.
actor GigaAMInstaller {
    let files: GigaAMFiles

    init(files: GigaAMFiles = GigaAMFiles()) {
        self.files = files
    }

    func download(_ model: GigaAMModel, cellular: Bool, progress: @escaping @Sendable (Double) -> Void) async throws {
        try Task.checkCancellation()
        guard !files.contains(model) else { return }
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
        let artifact = model.artifact
        let observer = DownloadObserver(size: artifact.bytes, progress: progress)
        let (temporary, response) = try await session.download(from: artifact.source, delegate: observer)
        defer { try? FileManager.default.removeItem(at: temporary) }
        try Task.checkCancellation()
        guard let http = response as? HTTPURLResponse, http.statusCode == 200, http.url?.scheme == "https" else {
            throw GigaAMError.download
        }
        progress(1)
        try files.install(temporary, as: model)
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

@MainActor
@Observable
final class GigaAMDownloads {
    static let shared = GigaAMDownloads()
    private let files: GigaAMFiles
    private let installer: GigaAMInstaller
    @ObservationIgnored private var task: Task<Void, Never>?
    private(set) var installed = Set<GigaAMModel>()
    private(set) var downloading: GigaAMModel?
    private(set) var progress = 0.0
    private(set) var errorMessage: String?

    init(files: GigaAMFiles = GigaAMFiles()) {
        self.files = files
        installer = GigaAMInstaller(files: files)
        refresh()
    }

    func refresh() {
        installed = Set(GigaAMModel.allCases.filter(files.contains))
    }

    func start(_ model: GigaAMModel, cellular: Bool) {
        guard task == nil, !files.contains(model) else { return }
        errorMessage = nil
        downloading = model
        progress = 0
        task = Task { [self] in
            defer {
                refresh()
                downloading = nil
                task = nil
            }
            do {
                try await installer.download(model, cellular: cellular) { [weak self] fraction in
                    Task { @MainActor in
                        guard let self, self.downloading == model else { return }
                        self.progress = max(self.progress, fraction)
                    }
                }
            } catch {
                guard !Task.isCancelled else { return }
                errorMessage = (error as? GigaAMError)?.errorDescription ?? GigaAMError.download.errorDescription
            }
        }
    }

    func cancel() {
        task?.cancel()
    }

    func remove(_ model: GigaAMModel) {
        do {
            try files.remove(model)
            refresh()
            errorMessage = nil
        } catch {
            errorMessage = String(localized: "Couldn’t remove GigaAM. Try again.")
        }
    }
}
