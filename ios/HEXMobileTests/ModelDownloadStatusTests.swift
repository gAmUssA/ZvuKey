import Foundation
import Testing
@testable import HEX

@MainActor
struct ModelDownloadStatusTests {
    @Test func mobileDataIsOfferedOnlyWhenItCanUnblockTheEnglishModel() {
        typealias Download = KeyboardParakeetDownload
        for state in [Download.State.idle, .failed("Offline")] {
            #expect(KeyboardParakeetStatus.offersMobileData(state: state, downloaded: false, hold: .notOnWiFi))
            #expect(!KeyboardParakeetStatus.offersMobileData(state: state, downloaded: true, hold: .notOnWiFi))
            let holds: [Download.Hold?] = [
                nil, .otherEngine, .notEnglish, .keyboardNotMeasured, .keyboardTooSmall, .needsSpace
            ]
            for hold in holds {
                #expect(!KeyboardParakeetStatus.offersMobileData(state: state, downloaded: false, hold: hold))
            }
        }
        #expect(!KeyboardParakeetStatus.offersMobileData(
            state: .downloading(0.5), downloaded: false, hold: .notOnWiFi
        ))
    }

    @Test func standardModelChoicesShowTheSizeWithoutImplyingWiFiIsRequired() {
        for model in SpeechModelChoice.allCases {
            #expect(model.detail.contains(model.downloadSize))
            #expect(!model.detail.contains("over Wi-Fi"))
        }
    }

    @Test func mobileDataPromptAndReleaseNotesAreLocalized() throws {
        let release = try #require(WhatsNew.release(forAppVersion: "1.0.0", build: 23))
        #expect(release.id == "1.0.0+23")
        let prompts = [
            "Wi-Fi or mobile data", "Waiting for Wi-Fi", "Parakeet Ultra is waiting for Wi-Fi.",
            "Use mobile data (%@)", "Allows mobile data for this download only.", "Opens Dictation settings.",
            "English only. Download size is %@.",
            "Parakeet Ultra covers 25 European languages. You can mix Russian and English in one sentence. " +
                "Download size is %@.",
            "Choose Wi-Fi or mobile data.", "Use mobile data once", "Allow cellular downloads",
            "For new GigaAM, TinyASR Lite, Rumble and Compact Ultra downloads. Data charges may apply.",
            "Download on Wi-Fi (%@)", "Retry on Wi-Fi (%@)", "Try again (%@)",
            "Check that ZvuKey can use mobile data in iPhone Settings, or switch to Wi-Fi."
        ] + release.items.flatMap { [$0.title.key, $0.detail.key] }
        for locale in ["ru", "zh-Hans"] {
            let path = try #require(Bundle.main.path(forResource: locale, ofType: "lproj"))
            let bundle = try #require(Bundle(path: path))
            for prompt in prompts {
                let localized = bundle.localizedString(forKey: prompt, value: prompt, table: nil)
                #expect(localized != prompt)
                #expect(localized.components(separatedBy: "%@").count == prompt.components(separatedBy: "%@").count)
            }
        }
    }

    @Test func firstTransferDoesNotSayThereAreNoDownloads() {
        let empty = ModelFileUsage(entries: [], hasUnavailableFiles: false)
        #expect(ModelFilesCard.summary(for: empty, transferring: true) == String(localized: "Downloading…"))
        #expect(ModelFilesCard.summary(for: empty, transferring: false) == String(localized: "No downloads"))
        let size = GigaAMModel.developer.artifact.bytes
        let installed = ModelFileUsage(
            entries: [.init(id: .appDev, bytes: size, incomplete: false)], hasUnavailableFiles: false
        )
        #expect(ModelFilesCard.summary(for: installed, transferring: true) == KeyboardParakeetDownload.format(size))
        #expect(ModelFilesCard.summary(for: installed, transferring: false) == KeyboardParakeetDownload.format(size))
    }

    @Test func transferReadingDistinguishesEarlyPartialAndNearlyCompleteDownloads() {
        let total = GigaAMModel.multilingual.artifact.bytes
        let early = ModelTransferProgress.reading(fraction: 0.0005, bytes: total)
        #expect(early.contains("<" + 0.01.formatted(.percent)))
        let halfway = ModelTransferProgress.reading(fraction: 0.5, bytes: total)
        #expect(halfway.contains(KeyboardParakeetDownload.format(total / 2)))
        #expect(halfway.contains(KeyboardParakeetDownload.format(total)))
        #expect(halfway.contains(0.5.formatted(.percent)))
        let almost = ModelTransferProgress.reading(fraction: 0.9999, bytes: total)
        #expect(almost.contains(0.99.formatted(.percent)))
    }

    @Test func failuresExplainHowToRetryWithoutHidingIntegrityFailures() {
        #expect(ModelDownload.networkMessage(for: URLError(.timedOut)) ==
            String(localized: "Download timed out. Check your connection and try again."))
        #expect(ModelDownload.networkMessage(for: URLError(.dataNotAllowed)) ==
            String(localized: "This network limits downloads. Try another Wi-Fi network or allow mobile data."))
        #expect(ModelDownload.networkMessage(for: URLError(.dataNotAllowed), cellular: true) ==
            String(localized: "Check that ZvuKey can use mobile data in iPhone Settings, or switch to Wi-Fi."))
        #expect(ModelDownload.networkMessage(for: URLError(.networkConnectionLost)) ==
            String(localized: "Download interrupted. Check your connection and try again."))
        #expect(ModelDownload.networkMessage(for: URLError(.badServerResponse)) == nil)
        #expect(ModelDownload.networkMessage(for: GigaAMError.integrity) == nil)
    }

    @Test func build21ExplainsProgressOnceOnUpgrade() throws {
        let suite = UUID().uuidString
        let store = try #require(UserDefaults(suiteName: suite))
        defer { store.removePersistentDomain(forName: suite) }
        let previous = try #require(WhatsNew.release(forAppVersion: "1.0.0", build: 20))
        let current = try #require(WhatsNew.release(forAppVersion: "1.0.0", build: 21))
        #expect(previous.id == "1.0.0+19")
        #expect(current.id == "1.0.0+21")
        WhatsNew.markSeen(previous, defaults: store)
        #expect(WhatsNew.decideAtLaunch(current, defaults: store, firstRun: false) == current)
        WhatsNew.markSeen(current, defaults: store)
        #expect(WhatsNew.decideAtLaunch(current, defaults: store, firstRun: false) == nil)
        for language in ["ru", "zh-Hans"] {
            let path = try #require(Bundle.main.path(forResource: language, ofType: "lproj"))
            let bundle = try #require(Bundle(path: path))
            let labels = [
                "Connecting…", "Downloading…", "%@ of %@", "Download timed out. Check your connection and try again.",
                "This network limits downloads. Try another Wi-Fi network or allow mobile data."
            ] + current.items.flatMap { [$0.title.key, $0.detail.key] }
            for key in labels {
                #expect(bundle.localizedString(forKey: key, value: key, table: nil) != key)
            }
        }
    }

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
