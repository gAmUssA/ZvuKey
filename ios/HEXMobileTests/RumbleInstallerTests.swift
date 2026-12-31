import CoreML
import Foundation
@testable import HEX
import Testing

struct RumbleInstallerTests {
    private static let archive = ProcessInfo.processInfo.environment["ZVUKEY_RUMBLE_FIXTURE"]

    private var root: URL { FileManager.default.temporaryDirectory.appending(path: UUID().uuidString) }

    @Test func partialOrCorruptDataIsNeverOffered() async throws {
        let folder = root
        defer { try? FileManager.default.removeItem(at: folder) }
        let installer = RumbleInstaller(pack: RumblePack(root: folder))
        #expect(!installer.hasFiles)
        #expect(!installer.pack.hasFiles)
        await #expect(throws: RumbleError.integrity) {
            try await installer.install { file in
                #expect(!installer.pack.hasFiles)
                try Data("incomplete".utf8).write(to: file)
            }
        }
        #expect(!installer.hasFiles)
        await #expect(throws: CancellationError.self) {
            try await installer.install { _ in throw CancellationError() }
        }
        #expect(!installer.hasFiles)
        try FileManager.default.createDirectory(at: installer.staging, withIntermediateDirectories: true)
        #expect(installer.hasFiles)
        #expect(!installer.pack.hasFiles)
        try installer.remove()
        try installer.remove()
        #expect(!installer.hasFiles)
    }

    @Test(.enabled(if: archive != nil))
    @MainActor func installsPinnedWeightsAndDetectsDamage() async throws {
        let folder = root
        defer { try? FileManager.default.removeItem(at: folder) }
        let archive = try URL(filePath: #require(Self.archive))
        let installer = RumbleInstaller(pack: RumblePack(root: folder))
        try await installer.install { target in
            try FileManager.default.copyItem(at: archive, to: target)
        }
        #expect(installer.pack.hasFiles)
        let flags = try installer.pack.directory.resourceValues(forKeys: [.isExcludedFromBackupKey])
        #expect(flags.isExcludedFromBackup == true)
        #expect(!FileManager.default.fileExists(atPath: installer.staging.path))
        try await installer.verify()
        let suite = UUID().uuidString
        let store = try #require(UserDefaults(suiteName: suite))
        defer { store.removePersistentDomain(forName: suite) }
        let download = KeyboardPackDownload(.rumble, root: folder, defaults: store)
        await download.checkFiles()
        #expect(download.installed && !download.needsRepair)
        #expect(download.activeLanguage == nil)
        let tiny = KeyboardPackSettings(.tinyASR, defaults: store)
        tiny.language = .ukrainian
        download.select(.ukrainian)
        #expect(download.language == nil)
        #expect(tiny.language == .ukrainian)
        if #available(iOS 26.0, *) {
            download.select(.russian)
            #expect(tiny.language == nil)
            #expect(download.activeLanguage == .russian)
            download.settings.loadGuard.setAside()
            download.refresh()
            #expect(download.paused)
            download.select(.english)
            #expect(download.activeLanguage == .english)
        }
        try await checkCompiledEncoder(in: installer)
        let handle = try FileHandle(forWritingTo: installer.pack.decoder)
        try handle.write(contentsOf: Data(repeating: 0, count: 128))
        try handle.close()
        await #expect(throws: RumbleError.integrity) { try await installer.verify() }
        await download.checkFiles()
        #expect(download.needsRepair && !download.installed)
        #expect(download.activeLanguage == nil)
        download.select(.russian)
        #expect(download.activeLanguage == nil)
        download.remove()
        #expect(download.language == nil)
        #expect(!installer.hasFiles)
    }

    private func checkCompiledEncoder(in installer: RumbleInstaller) async throws {
        let config = MLModelConfiguration()
        config.computeUnits = .cpuAndNeuralEngine
        let model = try await MLModel.load(contentsOf: installer.pack.encoder, configuration: config)
        #expect(Set(model.modelDescription.inputDescriptionsByName.keys) == ["mel", "mask"])
        #expect(model.modelDescription.outputDescriptionsByName["audio"]?.type == .multiArray)
        try await installer.verify()
    }

    @Test func compiledProgramsRejectChangesLinksAndFutureSchemas() throws {
        let folder = root
        let files = FileManager.default
        defer { try? files.removeItem(at: folder) }
        let pack = RumblePack(root: folder)
        try files.createDirectory(at: pack.encoder, withIntermediateDirectories: true)
        #expect(!RumbleCompilation.isPresent(in: pack))
        #expect(throws: RumbleError.integrity) { try RumbleCompilation.write(for: pack) }
        let program = pack.encoder.appending(path: "model.mil")
        let data = pack.encoder.appending(path: "coremldata.bin")
        try Data([1]).write(to: program)
        try Data([2]).write(to: data)
        try RumbleCompilation.write(for: pack)
        try RumbleCompilation.verify(pack)
        try files.removeItem(at: program)
        #expect(!RumbleCompilation.isPresent(in: pack))
        try files.createSymbolicLink(at: program, withDestinationURL: data)
        #expect(!RumbleCompilation.isPresent(in: pack))
        try files.removeItem(at: program)
        try Data([3]).write(to: program)
        #expect(RumbleCompilation.isPresent(in: pack))
        #expect(throws: RumbleError.integrity) { try RumbleCompilation.verify(pack) }
        try Data([1]).write(to: program)
        let link = pack.encoder.appending(path: "alias")
        try files.createSymbolicLink(at: link, withDestinationURL: data)
        #expect(throws: RumbleError.integrity) { try RumbleCompilation.verify(pack) }
        try files.removeItem(at: link)
        let record = pack.directory.appending(path: "compiler.json")
        try Data(#"{"schema_version":2,"digests":{}}"#.utf8).write(to: record)
        #expect(throws: RumbleError.integrity) { try RumbleCompilation.verify(pack) }
        try Data([1]).write(to: record)
        #expect(throws: RumbleError.integrity) { try RumbleCompilation.verify(pack) }
        try Data(repeating: 1, count: 16_385).write(to: record)
        #expect(!RumbleCompilation.isPresent(in: pack))
    }
}
