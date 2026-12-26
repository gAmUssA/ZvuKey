import Foundation
import Testing
@testable import HEX

@MainActor
struct ModelDownloadStatusTests {
    @Test func progressDoesNotMeanInstalled() {
        #expect(ModelDownloadStatus(progress: 0, installed: false) == .downloading(0))
        #expect(ModelDownloadStatus(progress: 0.65, installed: false) == .downloading(0.65))
        #expect(ModelDownloadStatus(progress: 1, installed: false) == .verifying)
        #expect(ModelDownloadStatus(progress: 1, installed: true) == .verifying)
        #expect(ModelDownloadStatus(progress: nil, installed: true) == .installed)
        #expect(ModelDownloadStatus(progress: nil, installed: false) == .available)
        #expect(ModelDownloadStatus(progress: nil, installed: false, failed: true) == .failed)
        #expect(ModelDownloadStatus(progress: nil, installed: false, hasFiles: true, failed: true) == .incomplete)
        #expect(ModelDownloadStatus(progress: nil, installed: true, failed: true) == .installed)
    }

    @Test func sectionsKeepCancelNearTheOriginalDownloadUntilInstallation() {
        let sections = ModelDownloadGroup.sections([
            (.speech(.multilingual), .available), (.speech(.developer), .installed),
            (.grammar, .verifying), (.punctuation, .installed)
        ])
        #expect(sections.map(\.id) == [.installed, .available])
        #expect(sections.map(\.items) == [[.speech(.developer), .punctuation], [.speech(.multilingual), .grammar]])
        #expect(sections.map(\.transferring) == [false, true])
        let pending = ModelDownloadGroup.sections([(.grammar, .available), (.punctuation, .available)])
        let downloading = ModelDownloadGroup.sections([(.grammar, .available), (.punctuation, .downloading(0.5))])
        #expect(pending.map(\.items) == downloading.map(\.items))
        #expect(pending.map(\.id) == downloading.map(\.id))
        #expect(pending.map(\.transferring) == [false])
        #expect(downloading.map(\.transferring) == [true])
        let retry = ModelDownloadGroup.sections([
            (.speech(.developer), .failed), (.grammar, .incomplete),
            (.speech(.multilingual), .downloading(0.2)), (.punctuation, .unavailable)
        ])
        #expect(retry.map(\.id) == [.attention, .available, .unavailable])
        #expect(retry.map(\.items) == [[.speech(.developer), .grammar], [.speech(.multilingual)], [.punctuation]])
        #expect(ModelDownloadGroup.sections([]).isEmpty)
    }

    @Test func fileSizesDistinguishTransferFromInstallation() {
        let grammar = RussianPackKind.grammar
        let punctuation = RussianPackKind.punctuation
        #expect(grammar.downloadBytes == 102_449_662)
        #expect(grammar.installedBytes == 160_094_233)
        #expect(punctuation.downloadBytes == 30_340_340)
        #expect(punctuation.installedBytes == 31_083_725)
        #expect(punctuation.transferSize.filter(\.isNumber) == "30")
        #expect(punctuation.expandedSize.filter(\.isNumber) == "31")
        #expect(grammar.transferSize.filter(\.isNumber) == "102")
        #expect(grammar.expandedSize.filter(\.isNumber) == "160")
    }

    @Test func existingIncompleteFolderCanBeRemovedAndRetried() throws {
        let root = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        let folder = root.appending(path: "partial-grammar")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: root) }
        let grammar = RussianGrammarDownload(pack: RussianGrammarPack(directory: folder))
        #expect(grammar.status == .incomplete)
        grammar.remove()
        #expect(grammar.status == .available)
        #expect(!FileManager.default.fileExists(atPath: folder.path))
        #expect(RussianPunctuationDownload(pack: nil).status == .unavailable)
    }

    @Test func publishingTheKeyboardCopyIsSeparateFromTheAppDownload() {
        let directory = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        let speech = GigaAMDownloads(
            files: GigaAMFiles(directory: directory), keyboard: nil, settings: LanguageSettings(defaults: nil)
        )
        #expect(speech.status(for: .developer) == .available)
        #if DEBUG
        speech.applyFixture(verifyingCopy: true)
        #expect(speech.status(for: .developer) == .installed)
        #expect(speech.preparingKeyboard)
        #expect(speech.status(for: .multilingual) == .available)
        #endif
    }
}
