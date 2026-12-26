import CoreML
import Foundation
import Observation
import SwiftUI

/// Gets Settings › Labs › Smart context autocorrect's typing model onto the iPhone, in the app
/// only: the keyboard makes no network request and compiles nothing. The release's zip is
/// downloaded to a `.partial` (resumed from where it stopped), checked for its exact size and
/// SHA-256 before anything is unpacked (a wrong file is deleted), unpacked with the cleanup
/// model's safe unzip, compiled here, and its tokenizer written as the table the keyboard
/// maps (`TypingLMTokenizer.compile`). The raw package and the zip go once that is done, and
/// the folder is marked complete last, so the keyboard never loads half of one.
nonisolated enum TypingLMInstaller {
    enum InstallError: ModelArchiveFailure, Equatable, LocalizedError {
        case badStatus(Int)
        case sizeMismatch(got: Int64, expected: Int64)
        case checksumMismatch
        case invalidBundle
        case compileFailed(String)

        var errorDescription: String? {
            switch self {
            case .badStatus(let status): "typing model download failed with HTTP \(status)"
            case .sizeMismatch(let got, let expected): "downloaded \(got) bytes for the typing model, expected \(expected)"
            case .checksumMismatch: "checksum mismatch for the typing model"
            case .invalidBundle: "the typing model bundle is invalid"
            case .compileFailed(let message): "could not compile the typing model: \(message)"
            }
        }
    }

    /// A model package is a handful of files; anything past these is not the release.
    static let archiveLimits = CleanupV3Archive.Limits(entries: 128, bytes: 256 << 20)
    /// Free space a download needs: the zip (70 MB), what it unpacks to (79 MB) and the
    /// compiled copy (72 MB) are all there for a moment, 221 MB, with room to spare.
    static let freeSpaceNeeded: Int64 = 300_000_000

    static func partialURL(for release: TypingLMModelStore.Release, in root: URL) -> URL {
        root.appendingPathComponent("\(release.asset).partial", isDirectory: false)
    }

    private static func stagingURL(in root: URL) -> URL {
        root.appendingPathComponent(".\(TypingLMModelStore.folderName).unpacking", isDirectory: true)
    }

    /// Downloads (`fetch` writes the zip to the URL it is given), verifies, unpacks, compiles
    /// and marks complete. Returns the installed folder; one already there for `release` is
    /// returned as it is. `preparing` is told once the download is in and checked.
    @discardableResult
    static func install(
        release: TypingLMModelStore.Release = TypingLMModelStore.release,
        root: URL = TypingLMModelStore.modelsRoot,
        fetch: (URL) async throws -> Void,
        compile: (URL) async throws -> URL = { try await MLModel.compileModel(at: $0) },
        preparing: () -> Void = {}
    ) async throws -> URL {
        let fm = FileManager.default
        try SpeechModelStore.prepareFolder(root)
        let target = root.appendingPathComponent(TypingLMModelStore.folderName, isDirectory: true)
        if TypingLMModelStore.installed(in: target, release: release, requiresMarker: true) != nil { return target }

        let partial = partialURL(for: release, in: root)
        try await archive(for: release).install(to: partial, fetch: fetch)
        preparing()

        let staging = stagingURL(in: root)
        try? fm.removeItem(at: staging)
        try fm.createDirectory(at: staging, withIntermediateDirectories: true)
        do {
            try CleanupV3Archive.unpack(
                archive: partial, destination: staging, roots: TypingLMModelStore.archiveEntries, limits: archiveLimits
            )
            let package = staging.appendingPathComponent(TypingLMModelStore.packageName, isDirectory: true)
            var isFolder: ObjCBool = false
            guard fm.fileExists(atPath: package.path, isDirectory: &isFolder), isFolder.boolValue,
                  [TypingLMModelStore.tokenizerName, TypingLMModelStore.metadataName, TypingLMModelStore.licensesName]
                      .allSatisfy({ fm.fileExists(atPath: staging.appendingPathComponent($0).path) }) else {
                throw InstallError.invalidBundle
            }
            // The tokenizer as the keyboard maps it; a tokenizer Hex would read differently
            // than the model was trained with fails here, not in the keyboard.
            let json = try Data(contentsOf: staging.appendingPathComponent(TypingLMModelStore.tokenizerName))
            guard let table = try? TypingLMTokenizer.compile(tokenizerJSON: json), TypingLMTokenizer(table: table) != nil else {
                throw InstallError.invalidBundle
            }
            try table.write(to: staging.appendingPathComponent(TypingLMModelStore.tokenizerTableName), options: .atomic)
            try Task.checkCancellation()

            let compiled: URL
            do {
                compiled = try await compile(package)
            } catch {
                throw InstallError.compileFailed(error.localizedDescription)
            }
            try fm.moveItem(at: compiled, to: staging.appendingPathComponent(release.compiledName, isDirectory: true))
            try fm.removeItem(at: package)
            try Task.checkCancellation()

            if fm.fileExists(atPath: target.path) { try fm.removeItem(at: target) }
            try fm.moveItem(at: staging, to: target)
            try Data(release.sha256.utf8).write(
                to: target.appendingPathComponent(TypingLMModelStore.completeMarker), options: .atomic
            )
            try? fm.removeItem(at: partial)
            return target
        } catch {
            try? fm.removeItem(at: staging)
            // A zip that verified but would not unpack or compile is no use kept; one a
            // cancel interrupted is still good.
            if !(error is CancellationError) { try? fm.removeItem(at: partial) }
            throw error
        }
    }

    /// Deletes the model and anything a download left; returns the bytes that freed. The
    /// marker goes first, so a keyboard that looks meanwhile finds nothing to load.
    @discardableResult
    static func remove(
        release: TypingLMModelStore.Release = TypingLMModelStore.release,
        root: URL = TypingLMModelStore.modelsRoot
    ) -> Int64 {
        let fm = FileManager.default
        let target = root.appendingPathComponent(TypingLMModelStore.folderName, isDirectory: true)
        let partial = partialURL(for: release, in: root)
        let staging = stagingURL(in: root)
        let freed = KeyboardParakeetDownload.bytesOnDisk(target) + KeyboardParakeetDownload.bytesOnDisk(staging)
            + (CleanupV3ModelStore.fileSize(of: partial) ?? 0)
        try? fm.removeItem(at: target.appendingPathComponent(TypingLMModelStore.completeMarker))
        for url in [target, staging, partial] { try? fm.removeItem(at: url) }
        return freed
    }

    static func archive(for release: TypingLMModelStore.Release = TypingLMModelStore.release) -> ModelArchive<InstallError> {
        ModelArchive(source: release.downloadURL, bytes: release.bytes, sha256: release.sha256)
    }
}

/// Settings › Labs › Smart context autocorrect's download as the page shows it. Runs in the
/// app only (never in `HEXKeyboard`): starts by itself on unmetered Wi-Fi (not cellular, a
/// personal hotspot or Low Data Mode) with `TypingLMInstaller.freeSpaceNeeded` free on iPhones
/// that pass `TypingLMHardwareGate.isEligible()`, pauses if the iPhone leaves Wi-Fi, and stops
/// until asked again when cancelled (for this session) or removed (`removedByUserKey`). Tapping
/// Download is the go-ahead for any connection.
@MainActor
@Observable
final class TypingLMDownload {
    typealias InstallRunner = @Sendable (
        _ progress: @escaping @Sendable (Double) -> Void,
        _ preparing: @escaping @Sendable () -> Void
    ) async throws -> Void

    static let shared = TypingLMDownload()
    /// Persisted when the user taps Remove so the model is not re-downloaded automatically until
    /// they tap Download, Try again, or switch Smart context autocorrect back on.
    static let removedByUserKey = "experiments.smartContextAutocorrect.removed"

    enum State: Equatable {
        case idle
        /// The share downloaded.
        case downloading(Double)
        /// Downloaded and checked: unpacking and compiling.
        case preparing
        case failed(String)
    }

    private(set) var state = State.idle
    /// Bumped when what is on the iPhone changed, so the page reads it again.
    private(set) var revision = 0
    @ObservationIgnored private var task: Task<Void, Never>?
    @ObservationIgnored private var runGeneration = 0
    @ObservationIgnored private var startedAutomatically = false
    /// Set when the user cancels or turns the switch off in this session.
    @ObservationIgnored private var suppressedForSession = false
    @ObservationIgnored private var watching = false
    @ObservationIgnored private let defaults: UserDefaults?
    @ObservationIgnored private let network: SpeechModelDownloadNetwork
    @ObservationIgnored private let isEligibleCheck: () -> Bool
    @ObservationIgnored private let isInstalledCheck: () -> Bool
    @ObservationIgnored private let freeBytesCheck: () -> Int64?
    @ObservationIgnored private let mayAutoDownloadInProcess: () -> Bool
    @ObservationIgnored private let installRunner: InstallRunner
    @ObservationIgnored private let removeRunner: () -> Int64

    init(
        defaults: UserDefaults? = KeyboardBridge.sharedDefaults,
        network: SpeechModelDownloadNetwork = .shared,
        isEligible: @escaping () -> Bool = { TypingLMHardwareGate.isEligible() },
        isInstalled: @escaping () -> Bool = { TypingLMModelStore.installed() != nil },
        freeBytes: @escaping () -> Int64? = { KeyboardParakeetDownload.freeBytes() },
        mayAutoDownloadInProcess: @escaping () -> Bool = {
            !ProcessInfo.processInfo.arguments.contains("--snap-state")
                && ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] == nil
        },
        install: @escaping InstallRunner = { onProgress, onPreparing in
            try await TypingLMInstaller.install(
                fetch: { partial in
                    let archive = TypingLMInstaller.archive()
                    try await archive.fetch(to: partial) { onProgress(Double($0) / Double(archive.bytes)) }
                },
                preparing: onPreparing
            )
        },
        remove: @escaping () -> Int64 = { TypingLMInstaller.remove() }
    ) {
        self.defaults = defaults
        self.network = network
        self.isEligibleCheck = isEligible
        self.isInstalledCheck = isInstalled
        self.freeBytesCheck = freeBytes
        self.mayAutoDownloadInProcess = mayAutoDownloadInProcess
        self.installRunner = install
        self.removeRunner = remove
    }

    var isInstalled: Bool {
        _ = revision
        return isInstalledCheck()
    }

    var isRemovedByUser: Bool {
        defaults?.bool(forKey: Self.removedByUserKey) ?? false
    }

    /// What the model takes on the iPhone now.
    var installedBytes: Int64 {
        _ = revision
        return KeyboardParakeetDownload.bytesOnDisk(TypingLMModelStore.directory)
    }

    /// Starts the typing model download automatically on launch/foreground when the switch is on,
    /// the iPhone is eligible, the model is absent, the user has not cancelled or removed it, the
    /// connection is unmetered Wi-Fi, and at least `TypingLMInstaller.freeSpaceNeeded` is free.
    /// Tight disk space and transient automatic failures stay quietly at `.idle` ("Not downloaded").
    func startAutomaticallyIfNeeded() {
        guard mayAutoDownloadInProcess(),
              FullKeyboardSettings(defaults: defaults).smartContextAutocorrect,
              isEligibleCheck(),
              !isInstalled,
              task == nil,
              !suppressedForSession,
              !isRemovedByUser,
              case .idle = state else {
            return
        }
        watch()
        guard network.isUnmetered == true else { return }
        beginDownload(automatic: true)
    }

    /// The switch was turned on: the keyboard may try a load it had set aside again, and the
    /// model downloads by itself on unmetered Wi-Fi.
    func switchTurnedOn() {
        defaults?.removeObject(forKey: KeyboardNeuralLM.loadingKey)
        defaults?.removeObject(forKey: Self.removedByUserKey)
        suppressedForSession = false
        if case .failed = state { state = .idle }
        startAutomaticallyIfNeeded()
    }

    /// The switch was turned off: a download under way stops. What is on the iPhone stays
    /// until Remove.
    func switchTurnedOff() {
        suppressedForSession = true
        stopTask()
        if case .failed = state { state = .idle }
    }

    /// Download, tapped by the user: clears prior cancel/remove guards and runs on any connection.
    func start() {
        suppressedForSession = false
        defaults?.removeObject(forKey: Self.removedByUserKey)
        beginDownload(automatic: false)
    }

    private func beginDownload(automatic: Bool) {
        guard task == nil, !isInstalled, isEligibleCheck() else { return }
        if let free = freeBytesCheck(), free < TypingLMInstaller.freeSpaceNeeded {
            if !automatic {
                let needed = KeyboardParakeetDownload.format(TypingLMInstaller.freeSpaceNeeded)
                state = .failed(String(localized: "Free up \(needed) to download the typing model."))
            }
            return
        }
        startedAutomatically = automatic
        runGeneration += 1
        let generation = runGeneration
        let install = installRunner
        state = .downloading(0)
        let onProgress: @Sendable (Double) -> Void = { [weak self] share in
            Task { @MainActor [weak self] in self?.show(.downloading(share), generation: generation) }
        }
        let onPreparing: @Sendable () -> Void = { [weak self] in
            Task { @MainActor [weak self] in self?.show(.preparing, generation: generation) }
        }
        task = Task.detached(priority: .utility) { [weak self] in
            do {
                try await install(onProgress, onPreparing)
                guard !Task.isCancelled else { return }
                await self?.finish(.idle, generation: generation)
            } catch {
                guard !Task.isCancelled, !(error is CancellationError) else { return }
                print("typing model: install stopped: \(error)")
                var isNetworkError = error is URLError
                if case TypingLMInstaller.InstallError.badStatus = error { isNetworkError = true }
                let next: State = automatic
                    ? .idle
                    : .failed(isNetworkError ? TypingLMDownload.downloadFailed : TypingLMDownload.prepareFailed)
                await self?.finish(next, generation: generation)
            }
        }
    }

    private func watch() {
        network.watch()
        guard !watching else { return }
        watching = true
        network.observe { [weak self] unmetered in
            self?.networkChanged(unmetered)
        }
    }

    /// Off Wi-Fi, an automatic download stops (resuming from `.partial` back on Wi-Fi) without
    /// treating it as a user cancellation.
    private func networkChanged(_ unmetered: Bool) {
        if unmetered {
            startAutomaticallyIfNeeded()
        } else if task != nil, startedAutomatically {
            stopTask()
        }
    }

    private nonisolated static var downloadFailed: String {
        String(localized: "The typing model didn't download. Check your connection and try again.")
    }

    private nonisolated static var prepareFailed: String {
        String(localized: "The typing model couldn't be prepared. Try again.")
    }

    private func show(_ next: State, generation: Int) {
        guard task != nil, generation == runGeneration else { return }
        switch (state, next) {
        case (.downloading(let shown), .downloading(let share)) where share <= shown: return
        case (.preparing, .downloading): return
        default: state = next
        }
    }

    private func finish(_ next: State, generation: Int) {
        guard generation == runGeneration else { return }
        task = nil
        startedAutomatically = false
        state = next
        revision += 1
        // A keyboard that set a load aside may try this copy.
        defaults?.removeObject(forKey: KeyboardNeuralLM.loadingKey)
    }

    private func stopTask() {
        runGeneration += 1
        guard let running = task else { return }
        task = nil
        startedAutomatically = false
        running.cancel()
        state = .idle
    }

    /// Stops a download for this session; what it has stays for the next one to go on from.
    func cancel() {
        suppressedForSession = true
        stopTask()
    }

    func retry() {
        if case .failed = state { state = .idle }
        start()
    }

    /// Remove: the download stops, the model goes, and automatic download stays off until the
    /// user taps Download or switches Smart context autocorrect back on. Returns the bytes freed.
    @discardableResult
    func removeDownload() -> Int64 {
        defaults?.set(true, forKey: Self.removedByUserKey)
        suppressedForSession = true
        stopTask()
        let freed = removeRunner()
        state = .idle
        revision += 1
        return freed
    }
}

/// Under Smart context autocorrect in Settings › Labs: where its model stands in a few words,
/// and the one thing to do about it (Download, Cancel, Try again, Remove).
struct SmartContextStatus: View {
    let download: TypingLMDownload
    var eligible = TypingLMHardwareGate.isEligible()

    var body: some View {
        let installed = eligible && download.isInstalled
        let bytes = installed ? download.installedBytes : 0
        VStack(alignment: .leading, spacing: 8) {
            Text(Self.line(eligible: eligible, state: download.state, installedBytes: installed ? bytes : nil))
                .font(.footnote)
                .foregroundStyle(HexTheme.textMuted)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier("smart-context-status")
            if case .downloading(let share) = download.state {
                ProgressView(value: share)
                    .tint(HexTheme.textBase)
            }
            if eligible {
                action(installed: installed, bytes: bytes)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(HexTheme.textBase)
                    .buttonStyle(MultilingualStatusButtonStyle())
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 16)
        .padding(.bottom, 10)
    }

    @ViewBuilder
    private func action(installed: Bool, bytes: Int64) -> some View {
        switch download.state {
        case .downloading:
            Button("Cancel") { download.cancel() }
                .accessibilityIdentifier("smart-context-cancel")
        case .preparing:
            EmptyView()
        case .failed:
            Button("Try again") { download.retry() }
                .accessibilityIdentifier("smart-context-try-again")
        case .idle where installed:
            Button {
                download.removeDownload()
            } label: {
                if bytes > 0 {
                    Text("Remove (\(KeyboardParakeetDownload.wholeMegabytes(bytes)))")
                } else {
                    Text("Remove")
                }
            }
            .accessibilityIdentifier("smart-context-remove")
        case .idle:
            Button("Download") { download.start() }
                .accessibilityIdentifier("smart-context-download")
        }
    }

    /// What the line says. `installedBytes`: what the model takes on the iPhone, nil while
    /// it isn't there.
    static func line(
        eligible: Bool,
        state: TypingLMDownload.State,
        installedBytes: Int64?,
        downloadBytes: Int64 = TypingLMModelStore.release.bytes
    ) -> String {
        guard eligible else { return String(localized: "Needs an iPhone with 6 GB of memory") }
        switch state {
        case .downloading:
            return String(localized: "Downloading…")
        case .preparing:
            return String(localized: "Preparing model…")
        case .failed(let message):
            return message
        case .idle:
            // What it takes on the iPhone is on the Remove button beside it.
            if installedBytes != nil { return String(localized: "Ready") }
            return String(localized: "Not downloaded · \(KeyboardParakeetDownload.wholeMegabytes(downloadBytes))")
        }
    }
}