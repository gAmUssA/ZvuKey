import Foundation
@testable import HEX
import Testing

struct ModelFileUsageTests {
    @Test @MainActor func packControlsAndFileTotalsAgreeAfterAReceiptChange() throws {
        try withFiles { files in
            try files.install(files.grammar)
            let grammar = RussianGrammarDownload(pack: files.grammar)
            let installed = grammar.fileRevision
            #expect(grammar.status == .installed)
            #expect(!files.usage.isSubtotal)

            try FileManager.default.removeItem(at: files.grammar.receipt)
            grammar.refresh()
            #expect(grammar.fileRevision != installed)
            #expect(grammar.status == .incomplete)
            #expect(files.usage.isSubtotal)

            try UUID().uuidString.write(to: files.grammar.receipt, atomically: true, encoding: .utf8)
            grammar.refresh()
            #expect(grammar.status == .installed)
            #expect(!files.usage.isSubtotal)
        }
    }

    @Test @MainActor func buildSixteenExplainsModelFilesWithoutChangingBuildFifteen() throws {
        let release = try #require(WhatsNew.release(forAppVersion: "1.0.0", build: 16))
        #expect(release.id == "1.0.0+16")
        #expect(release.items.map { String(localized: $0.title) } == [
            String(localized: "Model files"), String(localized: "One model, two copies")
        ])
        #expect(WhatsNew.release(forAppVersion: "1.0.0", build: 15)?.id == "1.0.0+15")
    }

    @Test @MainActor func removalRefreshesEvenWhenTheKeyboardSwitchWasOff() throws {
        try withFiles { files in
            try files.installDev(in: files.app)
            try files.installDev(in: files.keyboard)
            try files.install(files.grammar)
            let speech = GigaAMDownloads(
                files: files.app, keyboard: files.keyboard, settings: LanguageSettings(defaults: nil)
            )
            let grammar = RussianGrammarDownload(pack: files.grammar)
            let speechRevision = speech.fileRevision
            let packRevision = grammar.fileRevision
            #expect(!speech.keyboardDevEnabled)
            #expect(files.usage.entries.count == 3)
            speech.remove(.developer)
            #expect(speech.fileRevision != speechRevision)
            #expect(files.usage.entries.map(\.id) == [.grammar])
            grammar.remove()
            #expect(grammar.fileRevision != packRevision)
            #expect(files.usage.entries.isEmpty)
        }
    }

    @Test func ignoresStagingDownloadsAndUnrelatedFiles() throws {
        try withFiles { files in
            try files.write(files.app.file(.developer).appendingPathExtension("partial"), size: 42)
            try files.write(files.keyboard.file(.developer).appendingPathExtension("partial"), size: 3)
            try files.write(files.grammar.directory.appendingPathExtension("partial").appending(path: "model.ort"))
            try files.write(files.app.directory.appending(path: "unrelated"))
            #expect(files.usage.entries.isEmpty)
            #expect(!files.usage.isSubtotal)
        }
    }

    @Test func distinguishesTheKeyboardCopyAndRefreshesAfterRemoval() throws {
        try withFiles { files in
            try files.install(files.grammar)
            try files.install(files.punctuation)
            try files.installDev(in: files.app)
            let appOnly = files.usage
            #expect(appOnly.entries.map(\.id) == [.appDev, .grammar, .punctuation])
            #expect(appOnly.entries.map(\.bytes) == [255_076_352, 160_094_233, 31_083_725])
            #expect(appOnly.bytes == 446_254_310)
            #expect(!appOnly.isSubtotal)
            try files.installDev(in: files.keyboard)
            #expect(files.usage.entries.map(\.id) == [.appDev, .keyboardDev, .grammar, .punctuation])
            #expect(files.usage.bytes == 701_330_662)
            try files.keyboard.remove(.developer)
            #expect(files.usage == appOnly)
            try files.installDev(in: files.keyboard)
            try files.write(files.app.file(.multilingual), size: GigaAMModel.multilingual.artifact.bytes)
            #expect(files.usage.bytes == 1_528_879_462)
            try files.app.remove(.developer)
            #expect(files.usage.entries.map(\.id) == [.keyboardDev, .multilingual, .grammar, .punctuation])
        }
    }

    @Test func incompleteOrMissingReceiptShowsKnownBytesWithoutClaimingAnInstall() throws {
        try withFiles { files in
            try files.install(files.grammar)
            try files.write(files.grammar.directory.appending(path: "unrelated"))
            try FileManager.default.removeItem(at: files.grammar.receipt)
            #expect(files.usage.entries == [.init(id: .grammar, bytes: 160_094_233, incomplete: true)])
            try files.write(files.grammar.receipt, size: 36)
            #expect(files.usage.isSubtotal)
            try FileManager.default.removeItem(at: files.grammar.model)
            try files.write(files.app.file(.multilingual), size: 32)
            #expect(files.usage.entries == [
                .init(id: .multilingual, bytes: 32, incomplete: true),
                .init(id: .grammar, bytes: 23_968_649, incomplete: true)
            ])
            try RussianGrammarInstaller(pack: files.grammar).remove()
            #expect(files.usage.entries.map(\.id) == [.multilingual])
        }
    }

    @Test func distinguishesNoDownloadsFromUnavailableSharedFiles() throws {
        try withFiles { files in
            #expect(files.usage == ModelFileUsage(entries: [], hasUnavailableFiles: false))
            try files.installDev(in: files.app)
            let usage = ModelFileUsage.measure(app: files.app, keyboard: nil, grammar: nil, punctuation: nil)
            #expect(usage.hasUnavailableFiles)
            #expect(usage.isSubtotal)
            #expect(usage.bytes == 255_076_352)
        }
    }

    @Test func countsHardLinkedFilesOnce() throws {
        try withFiles { files in
            try files.installDev(in: files.app)
            try FileManager.default.createDirectory(at: files.keyboard.directory, withIntermediateDirectories: true)
            try FileManager.default.linkItem(at: files.app.file(.developer), to: files.keyboard.file(.developer))
            #expect(files.usage.bytes == 255_076_352)
            #expect(files.usage.entries.map(\.id) == [.appDev])
            try files.app.remove(.developer)
            #expect(files.usage.entries.map(\.id) == [.keyboardDev])
        }
    }

    @Test func neverFollowsAnAliasToAnotherFolder() throws {
        try withFiles { files in
            let manager = FileManager.default
            let unrelated = GigaAMFiles(directory: files.root.appending(path: "Other"))
            try files.installDev(in: unrelated)
            try manager.createSymbolicLink(at: files.keyboard.directory, withDestinationURL: unrelated.directory)
            let result = files.usage
            #expect(result.hasUnavailableFiles)
            #expect(result.entries.isEmpty)
        }
    }

    @Test func neverFollowsASymbolicLinkToAnotherFile() throws {
        try withFiles { files in
            let manager = FileManager.default
            let unrelated = files.root.appending(path: "unrelated")
            try files.write(unrelated)
            try manager.createDirectory(at: files.app.directory, withIntermediateDirectories: true)
            try manager.createSymbolicLink(at: files.app.file(.developer), withDestinationURL: unrelated)
            #expect(files.usage.hasUnavailableFiles)
            #expect(files.usage.entries.isEmpty)
        }
    }

    @Test func zeroBytesInAPublishedFolderIsAnIncompleteInstall() throws {
        try withFiles { files in
            try FileManager.default.createDirectory(at: files.punctuation.directory, withIntermediateDirectories: true)
            let result = files.usage
            #expect(result.isSubtotal)
            #expect(!result.hasUnavailableFiles)
            #expect(result.entries == [.init(id: .punctuation, bytes: 0, incomplete: true)])
        }
    }

    @Test func skipsSymlinksAndRejectsUnexpectedFileTypes() throws {
        try withFiles { files in
            let manager = FileManager.default
            try files.installDev(in: files.app)
            try manager.createSymbolicLink(at: files.keyboard.directory, withDestinationURL: files.app.directory)
            try manager.createSymbolicLink(
                at: files.app.file(.multilingual), withDestinationURL: files.app.file(.developer)
            )
            try manager.createDirectory(at: files.grammar.model, withIntermediateDirectories: true)
            try files.write(files.punctuation.directory)
            let result = files.usage
            #expect(result.hasUnavailableFiles)
            #expect(result.bytes == 255_076_352)
            #expect(result.entries.map(\.id) == [.appDev, .grammar])
            #expect(result.entries.last?.incomplete == true)
        }
    }
}

extension ModelFileUsageTests {
    @Test func modelCenterCountsOnlyPublishedSpeechFoldersAndTheIncludedTrial() throws {
        try withFiles { files in
            let root = files.root.appending(path: "SpeechModels")
            let english = root.appending(path: SpeechModelStore.parakeetV2Folder)
            let ultra = root.appending(path: SpeechModelStore.parakeetUltraFolder)
            let tiny = TinyASRPack(root: root)
            let rumble = RumblePack(root: root)
            try files.write(english.appending(path: "encoder.mlmodelc/coremldata.bin"), size: 10)
            try files.write(english.appending(path: "resuming.partial"), size: 99)
            try files.write(root.appending(path: "unrelated/file"), size: 99)
            try files.write(ultra.appending(path: "weights/file"), size: 20)
            SpeechModelStore.markComplete(english)
            try files.write(tiny.file(.recognizer), size: 30)
            try files.write(rumble.decoder, size: 40)
            try files.write(CompactUltraModel.directory(in: root).appending(path: "weights/bin"), size: 50)
            let normal = files.inventory(root)
            #expect(normal.entries.map(\.id) == [.english, .ultra, .tinyASR, .rumble])
            #expect(normal.entries.map(\.incomplete) == [false, true, true, true])
            #expect(normal.bytes == 100)
            #expect(!normal.hasUnavailableFiles)
            let trial = files.inventory(root, includingCompact: true)
            #expect(trial.entries.last?.id == .compactUltra)
            #expect(trial.bytes == 150)
            #expect(trial.isSubtotal)
        }
    }

    @Test func modelCenterSkipsAliasesAndCountsSharedFileIdentitiesOnce() throws {
        try withFiles { files in
            let manager = FileManager.default
            let speech = files.root.appending(path: "SpeechModels")
            let tiny = TinyASRPack(root: speech)
            let external = files.root.appending(path: "external")
            try files.write(external.appending(path: "weights"), size: 40)
            try files.write(tiny.panels, size: 12)
            try manager.linkItem(at: tiny.panels, to: tiny.file(.recognizer))
            try manager.createSymbolicLink(at: tiny.directory.appending(path: "link"), withDestinationURL: external)
            try manager.createSymbolicLink(at: RumblePack(root: speech).directory, withDestinationURL: external)
            let usage = files.inventory(speech)
            #expect(usage.entries == [.init(id: .tinyASR, bytes: 12, incomplete: true)])
            #expect(usage.hasUnavailableFiles)
            #expect(usage.isSubtotal)
        }
    }

    private func withFiles(_ check: (Files) throws -> Void) throws {
        let root = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        let result = Result { try check(Files(root: root)) }
        try FileManager.default.removeItem(at: root)
        try result.get()
    }

    private struct Files {
        let root: URL
        var app: GigaAMFiles { GigaAMFiles(directory: root.appending(path: "App", directoryHint: .isDirectory)) }
        var keyboard: GigaAMFiles { GigaAMFiles(directory: root.appending(path: "Dev", directoryHint: .isDirectory)) }
        var grammar: RussianGrammarPack { RussianGrammarPack(directory: root.appending(path: "Grammar")) }
        var punctuation: RussianPunctuationPack {
            RussianPunctuationPack(directory: root.appending(path: "Punctuation"))
        }

        var usage: ModelFileUsage {
            ModelFileUsage.measure(app: app, keyboard: keyboard, grammar: grammar, punctuation: punctuation)
        }

        func inventory(_ folder: URL, includingCompact: Bool = false) -> ModelFileUsage {
            ModelFileUsage.measure(
                app: app, keyboard: keyboard, grammar: grammar, punctuation: punctuation,
                speechRoot: folder, includingCompact: includingCompact
            )
        }

        func installDev(in directory: GigaAMFiles) throws {
            try write(directory.file(.developer), size: GigaAMModel.developer.artifact.bytes)
        }

        func install<Pack: RussianModelPack>(_ pack: Pack) throws {
            for (name, pin) in Pack.files {
                try write(pack.directory.appending(path: name), size: pin.bytes)
            }
            try UUID().uuidString.write(to: pack.receipt, atomically: true, encoding: .utf8)
        }

        func write(_ file: URL, size: Int64 = 1) throws {
            let directory = file.deletingLastPathComponent()
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
            try Data().write(to: file)
            let handle = try FileHandle(forWritingTo: file)
            let result = Result { try handle.truncate(atOffset: UInt64(size)) }
            try handle.close()
            try result.get()
        }
    }
}
