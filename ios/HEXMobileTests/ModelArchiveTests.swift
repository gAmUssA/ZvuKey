import CryptoKit
import XCTest
@testable import HEX

/// The download every on-device model's installer shares, against a stubbed server.
final class ModelArchiveTests: XCTestCase {
    private enum Failure: ModelArchiveFailure, Equatable {
        case badStatus(Int)
        case sizeMismatch(got: Int64, expected: Int64)
        case checksumMismatch
    }

    private let zip = Data((0..<4_000).map { UInt8(truncatingIfNeeded: $0 * 7) })
    private var folder: URL!
    private var partial: URL { folder.appendingPathComponent("model.zip.partial") }

    override func setUpWithError() throws {
        folder = FileManager.default.temporaryDirectory.appendingPathComponent("ModelArchiveTests-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    }

    override func tearDownWithError() throws {
        ArchiveServer.answer = nil
        try FileManager.default.removeItem(at: folder)
    }

    /// Installs `zip` from a server that answers `status` and `body`; returns the Range asked for.
    @discardableResult
    private func install(status: Int, body: Data, progress: @escaping @Sendable (Int64) -> Void = { _ in }) async throws -> String? {
        let asked = Asked()
        ArchiveServer.answer = { request in
            asked.range = request.value(forHTTPHeaderField: "Range")
            return (status, body)
        }
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [ArchiveServer.self]
        let session = URLSession(configuration: configuration)
        defer { session.invalidateAndCancel() }
        let archive = ModelArchive<Failure>(
            source: URL(string: "https://models.invalid/model.zip")!, bytes: Int64(zip.count),
            sha256: SHA256.hash(data: zip).map { String(format: "%02x", $0) }.joined()
        )
        try await archive.install(to: partial) { try await archive.fetch(to: $0, session: session, progress: progress) }
        return asked.range
    }

    private func assertRefused(status: Int, body: Data, as expected: Failure, line: UInt = #line) async {
        do {
            try await install(status: status, body: body)
            XCTFail("accepted", line: line)
        } catch {
            XCTAssertEqual(error as? Failure, expected, line: line)
        }
    }

    func testAFreshDownloadIsWrittenAndReportsItsEnd() async throws {
        let last = Asked()
        let range = try await install(status: 200, body: zip) { last.bytes = $0 }
        XCTAssertNil(range)
        XCTAssertEqual(try Data(contentsOf: partial), zip)
        XCTAssertEqual(last.bytes, Int64(zip.count))
    }

    func testAnInterruptedDownloadResumesWhereItStopped() async throws {
        try zip.prefix(1_500).write(to: partial)
        let range = try await install(status: 206, body: zip.dropFirst(1_500))
        XCTAssertEqual(range, "bytes=1500-")
        XCTAssertEqual(try Data(contentsOf: partial), zip)
    }

    func testAServerThatIgnoresTheRangeStartsOver() async throws {
        try Data(repeating: 0xFF, count: 1_500).write(to: partial)
        try await install(status: 200, body: zip)
        XCTAssertEqual(try Data(contentsOf: partial), zip)
    }

    func testAnErrorPageIsRefusedAndKeepsWhatWasDownloaded() async throws {
        try zip.prefix(1_500).write(to: partial)
        await assertRefused(status: 503, body: Data("busy".utf8), as: .badStatus(503))
        XCTAssertEqual(try Data(contentsOf: partial), zip.prefix(1_500))
    }

    func testATooLongDownloadStopsBeforeItsExtraBytesAreWritten() async throws {
        await assertRefused(
            status: 200, body: zip + Data([1]),
            as: .sizeMismatch(got: Int64(zip.count) + 1, expected: Int64(zip.count))
        )
        XCTAssertLessThanOrEqual(try Data(contentsOf: partial).count, zip.count)
    }

    func testAShortOrAlteredDownloadIsDeleted() async throws {
        await assertRefused(status: 200, body: zip.dropLast(), as: .sizeMismatch(got: Int64(zip.count) - 1, expected: Int64(zip.count)))
        XCTAssertFalse(FileManager.default.fileExists(atPath: partial.path))
        var altered = zip
        altered[10] ^= 0xFF
        await assertRefused(status: 200, body: altered, as: .checksumMismatch)
        XCTAssertFalse(FileManager.default.fileExists(atPath: partial.path))
    }
}

/// What the server was asked and the progress reported; written before the download returns.
private final class Asked: @unchecked Sendable {
    var range: String?
    var bytes: Int64 = 0
}

private final class ArchiveServer: URLProtocol, @unchecked Sendable {
    nonisolated(unsafe) static var answer: ((URLRequest) -> (status: Int, body: Data))?

    override class func canInit(with _: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        guard let (status, body) = Self.answer?(request), let url = request.url,
              let response = HTTPURLResponse(url: url, statusCode: status, httpVersion: "HTTP/1.1", headerFields: nil) else {
            client?.urlProtocol(self, didFailWithError: URLError(.badServerResponse))
            return
        }
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: body)
        client?.urlProtocolDidFinishLoading(self)
    }

    override func stopLoading() {}
}
