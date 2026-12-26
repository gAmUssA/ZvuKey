import XCTest
@testable import HEX

@MainActor
final class KeyboardParakeetDownloadTests: XCTestCase {
    /// A download that ends only when told, as a cancelled transfer does once its last write is done.
    private actor Transfer {
        private(set) var starts = 0
        private var waiting: [CheckedContinuation<Void, Never>] = []

        func run() async {
            starts += 1
            await withCheckedContinuation { waiting.append($0) }
        }

        func finish() {
            waiting.forEach { $0.resume() }
            waiting = []
        }
    }

    private func waitForStarts(_ count: Int, of transfer: Transfer) async throws {
        for _ in 0..<500 {
            if await transfer.starts == count { return }
            try await Task.sleep(for: .milliseconds(10))
        }
        XCTFail("the download never started")
    }

    func testADownloadAskedForWhileStoppingStartsAfterTheCleanUp() async throws {
        let transfer = Transfer()
        let download = KeyboardParakeetDownload(download: { _ in await transfer.run() }, mayStart: { true })
        download.startIfWanted()
        try await waitForStarts(1, of: transfer)

        var cleanUps = 0
        let first = Task { await download.stop { cleanUps += 1 } }
        let second = Task { await download.stop { cleanUps += 1 } }
        await Task.yield()
        download.startIfWanted()
        // Long enough for a wrongly started transfer to show up.
        try await Task.sleep(for: .milliseconds(50))
        let early = await transfer.starts
        XCTAssertEqual(early, 1, "the old transfer may still write")
        XCTAssertEqual(cleanUps, 0)

        await transfer.finish()
        await first.value
        await second.value
        XCTAssertEqual(cleanUps, 2)
        try await waitForStarts(2, of: transfer)
        XCTAssertEqual(cleanUps, 2, "nothing deletes the new download's files")
        XCTAssertEqual(download.state, .downloading(0))

        let last = Task { await download.stop() }
        await Task.yield()
        await transfer.finish()
        await last.value
        XCTAssertEqual(download.state, .idle)
    }
}
