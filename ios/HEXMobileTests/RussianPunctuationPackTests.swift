import Foundation
import Testing
@testable import HEX

struct RussianPunctuationPackTests {
    private static let files = ProcessInfo.processInfo.environment["ZVUKEY_PUNCTUATION_FIXTURES"]
    private static let live = ProcessInfo.processInfo.environment["ZVUKEY_TEST_PUNCTUATION_DOWNLOAD"] == "1"
    private let directory = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)

    @Test @MainActor func creditsTheOptionalModelAndTheConversion() {
        let credit = AcknowledgementsView.shown.first { $0.title.contains("RUPunct") }
        #expect(credit?.body.contains("ekhodzitsky/rupunct-small-onnx") == true)
        #expect(credit?.body.contains("MIT License") == true)
        #expect(credit?.body.contains("Permission is hereby granted") == true)
    }

    @Test func cancelledTransferAndIncompletePackLeaveNothingActive() async throws {
        let pack = RussianPunctuationPack(directory: directory)
        let installer = RussianPunctuationInstaller(pack: pack)
        defer { try? installer.remove() }
        let cancelled = Task {
            withUnsafeCurrentTask { $0?.cancel() }
            try await installer.download(cellular: false) { _ in Issue.record("Unexpected transfer") }
        }
        await #expect(throws: CancellationError.self) { try await cancelled.value }
        try installer.prepare()
        let fixture = installer.staging.appending(path: "fixture")
        try Data("incomplete".utf8).write(to: fixture)
        #expect(throws: RussianPackError.integrity) { try installer.makeIndex(fixture) }
        #expect(throws: RussianPackError.integrity) { try installer.splitEmbedding(fixture) }
        #expect(throws: RussianPackError.integrity) { try installer.commit() }
        #expect(pack.installedID == nil)
        #expect(!FileManager.default.fileExists(atPath: directory.path))
        try installer.remove()
        #expect(!FileManager.default.fileExists(atPath: installer.staging.path))
    }

    @Test(.enabled(if: Self.files != nil)) func verifiesInputIndexAndEachOutputBeforeReplacement() throws {
        let source = URL(fileURLWithPath: try #require(Self.files))
        let pack = RussianPunctuationPack(directory: directory)
        let installer = RussianPunctuationInstaller(pack: pack)
        defer { try? installer.remove() }
        try installer.installFixtures(from: source)
        let receipt = try #require(pack.installedID)
        let table = try RussianTable(file: pack.verify("pieces.dat"))
        #expect(table["[CLS]"] == "2")
        #expect(table["[SEP]"] == "3")
        #expect(table.tokenize("завтра", unknown: 1) != [1])
        #expect(table.tokenize("нет💡", unknown: 1) == [1])
        let options = try directory.resourceValues(forKeys: [.isExcludedFromBackupKey])
        #expect(options.isExcludedFromBackup == true)
        try installer.prepare()
        try installer.makeIndex(source.appending(path: "vocab.txt"))
        try installer.splitEmbedding(source.appending(path: "rupunct_small_int8.onnx"))
        let file = try FileHandle(forWritingTo: installer.staging.appending(path: "labels.onnx"))
        try file.write(contentsOf: Data([0xff]))
        try file.close()
        #expect(throws: RussianPackError.integrity) { try installer.commit() }
        #expect(pack.installedID == receipt)
        try installer.installFixtures(from: source)
        #expect(try #require(pack.installedID) != receipt)
        try installer.remove()
        #expect(pack.installedID == nil)
    }

    @Test(.enabled(if: Self.files != nil)) func usesActualLogitsAndFailsBackOnLowMemoryOrDamage() async throws {
        let pack = RussianPunctuationPack(directory: directory)
        let installer = RussianPunctuationInstaller(pack: pack)
        defer { try? installer.remove() }
        try installer.installFixtures(from: URL(fileURLWithPath: try #require(Self.files)))
        let normal = RussianGrammar(pack: nil, punctuation: pack, available: { Int.max })
        let limited = RussianGrammar(pack: nil, punctuation: pack, available: { RussianPunctuation.loadBudget - 1 })
        let options = RussianReviewOptions(
            capitalize: true, endsWithPeriod: true, developerTerms: true, mayReplacePeriod: true
        )
        let sentence = "Если будет дождь мы останемся дома."
        #expect(await normal.review(sentence, options: options) == "Если будет дождь, мы останемся дома.")
        #expect(await limited.review(sentence, options: options) == nil)
        for checker in [normal, limited] {
            for (input, expected) in [
                ("спасибо всё получилось", "Спасибо, всё получилось."),
                ("я хотела узнать когда откроется магазин", "Я хотела узнать, когда откроется магазин."),
                ("когда закончишь напиши в Slack", "Когда закончишь, напиши в Slack."),
                ("можно ли перенести встречу на пятницу", "Можно ли перенести встречу на пятницу?")
            ] {
                #expect(await checker.review(input, options: options) == expected)
                #expect(await checker.review(expected, options: options) == nil)
            }
        }
        #expect(await limited.review("открой докер", options: options) == "Открой Docker.")
        let vectors = try pack.verify("vectors")
        let file = try FileHandle(forUpdating: vectors)
        let byte = try #require(try file.read(upToCount: 1)?.first)
        try file.seek(toOffset: 0)
        try file.write(contentsOf: Data([byte ^ 1]))
        try file.close()
        #expect(pack.installedID != nil)
        #expect(await normal.review(sentence, options: options) == nil)
        #expect(await normal.review("я думаю что успею", options: options) == "Я думаю, что успею.")
        #expect(await normal.review("можно ли войти.", options: options) == "Можно ли войти?")
    }

    @Test(.enabled(if: Self.live)) func pinnedHuggingFaceDownload() async throws {
        let pack = RussianPunctuationPack(directory: directory)
        let installer = RussianPunctuationInstaller(pack: pack)
        defer { try? installer.remove() }
        try await installer.download(cellular: false) { value in
            #expect((0...1).contains(value))
        }
        #expect(pack.installedID != nil)
        #expect(!FileManager.default.fileExists(atPath: installer.staging.path))
    }
}

extension RussianPunctuationInstaller {
    func installFixtures(from source: URL) throws {
        defer { discardStaging() }
        try prepare()
        try makeIndex(source.appending(path: "vocab.txt"))
        try splitEmbedding(source.appending(path: "rupunct_small_int8.onnx"))
        try commit()
    }
}
