import Foundation
@testable import HEX
import Synchronization
import Testing

struct ModelDownloadTests {
    private func fetch(
        _ path: String = "chunks", size: Int64 = 524_288, cellular: Bool = false,
        progress: @escaping @Sendable (Double) -> Void = { _ in },
        install: @Sendable (URL) throws -> Void = { _ in Issue.record("Unexpected installation") }
    ) async throws {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [ModelResponse.self]
        let url = try #require(URL(string: "https://model.invalid/\(path)"))
        try await ModelDownload.fetch(
            source: url, size: size, cellular: cellular,
            configuration: configuration, progress: progress, install: install
        )
    }

    @Test(arguments: [false, true])
    func appliesTheChosenNetworkToEachTransfer(cellular: Bool) async throws {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [ModelResponse.self]
        configuration.allowsCellularAccess = !cellular
        configuration.allowsExpensiveNetworkAccess = !cellular
        configuration.allowsConstrainedNetworkAccess = !cellular
        let source = try #require(URL(string: "https://model.invalid/chunks"))
        try await ModelDownload.fetch(
            source: source, size: 524_288, cellular: cellular, configuration: configuration,
            progress: { _ in }, install: { _ in }
        )
        #expect(configuration.allowsCellularAccess == cellular)
        #expect(configuration.allowsExpensiveNetworkAccess == cellular)
        #expect(configuration.allowsConstrainedNetworkAccess == cellular)
    }

    @Test func reportsIntermediateProgressBeforeInstallation() async throws {
        let updates = Mutex<[Double]>([])
        let installed = Mutex<URL?>(nil)
        try await fetch(progress: { fraction in
            updates.withLock { $0.append(fraction) }
        }, install: { file in
            installed.withLock { $0 = file }
            let fractions = updates.withLock { $0 }
            #expect(fractions.contains { $0 > 0 && $0 < 1 })
            #expect(fractions.last == 1)
            #expect(fractions.filter { $0 == 1 }.count == 1)
            #expect(fractions == fractions.sorted())
            let contents = try Data(contentsOf: file)
            #expect(contents.count == 524_288)
        })
        let file = try #require(installed.withLock { $0 })
        #expect(!FileManager.default.fileExists(atPath: file.path))
    }

    @Test func shortFileWrongStatusAndInsecureResponseNeverReachVerification() async {
        for path in ["short", "status", "downgrade"] {
            await #expect(throws: URLError.self) {
                try await fetch(path, progress: { #expect($0 < 1) })
            }
        }
    }

    @Test func oversizedStreamStopsEvenWithNoContentLength() async {
        for path in ["chunks", "unknown"] {
            await #expect(throws: URLError(.dataLengthExceedsMaximum)) {
                try await fetch(path, size: 120_000, progress: { #expect($0 < 1) })
            }
        }
    }

    @Test func unknownContentLengthStillReportsProgressAgainstPinnedSize() async throws {
        let first = Mutex<Double?>(nil)
        try await fetch("unknown", progress: { fraction in
            first.withLock { if $0 == nil { $0 = fraction } }
        }, install: { _ in
            let fraction = try #require(first.withLock { $0 })
            #expect(fraction > 0 && fraction < 1)
        })
    }

    @Test func installFailureRemovesTemporaryFile() async throws {
        let installed = Mutex<URL?>(nil)
        await #expect(throws: GigaAMError.integrity) {
            try await fetch(install: { file in
                installed.withLock { $0 = file }
                throw GigaAMError.integrity
            })
        }
        let file = try #require(installed.withLock { $0 })
        #expect(!FileManager.default.fileExists(atPath: file.path))
    }

    @Test func interruptedDownloadPreservesTheNetworkError() async {
        await #expect {
            try await fetch("timeout", progress: { #expect($0 < 1) })
        } throws: { error in
            (error as? URLError)?.code == .timedOut
        }
    }

    @Test(.timeLimit(.minutes(1)), arguments: [false, true])
    func cancellationStopsAPartialDownloadAndAllowsRetry(cellular: Bool) async throws {
        let (events, continuation) = AsyncStream<Double>.makeStream()
        let download = Task {
            defer { continuation.finish() }
            try await fetch("hold", cellular: cellular, progress: { continuation.yield($0) })
        }
        var iterator = events.makeAsyncIterator()
        let first = await iterator.next()
        download.cancel()
        let progress = try #require(first)
        #expect(progress > 0 && progress < 1)
        await #expect {
            try await download.value
        } throws: { error in
            (error as? URLError)?.code == .cancelled
        }
        let retry = Mutex(false)
        try await fetch(install: { _ in retry.withLock { $0 = true } })
        #expect(retry.withLock { $0 })
    }

    @Test func cancellationBeforeStartingNeverInstalls() async {
        let transfer = Task {
            withUnsafeCurrentTask { $0?.cancel() }
            try await fetch(progress: { _ in Issue.record("Unexpected progress") })
        }
        await #expect(throws: CancellationError.self) { try await transfer.value }
    }
}

private final class ModelResponse: URLProtocol, @unchecked Sendable {
    override static func canInit(with request: URLRequest) -> Bool { request.url?.host == "model.invalid" }
    override static func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        let path = request.url?.lastPathComponent
        let address = path == "downgrade" ? URL(string: "http://model.invalid/redirect") : request.url
        guard let url = address, let response = HTTPURLResponse(
            url: url, statusCode: path == "status" ? 403 : 200, httpVersion: "HTTP/1.1",
            headerFields: path == "unknown" ? nil : ["Content-Length": "524288"]
        ) else {
            client?.urlProtocol(self, didFailWithError: URLError(.badServerResponse))
            return
        }
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        for index in 0 ..< (path == "short" ? 6 : 8) {
            client?.urlProtocol(self, didLoad: Data(repeating: UInt8(index), count: 65536))
            if path == "hold" { return }
            if path == "timeout" {
                client?.urlProtocol(self, didFailWithError: URLError(.timedOut))
                return
            }
        }
        client?.urlProtocolDidFinishLoading(self)
    }

    override func stopLoading() {}
}
