import Foundation
import Observation

/// An explicit, foreground download. Never forward cookies, authorization or speech data.
actor GigaAMInstaller {
    let files: GigaAMFiles

    init(files: GigaAMFiles = GigaAMFiles()) {
        self.files = files
    }

    func publishDeveloper(to keyboard: GigaAMFiles) throws {
        try keyboard.publishDeveloper(from: files)
    }

    func download(_ model: GigaAMModel, cellular: Bool, progress: @escaping @Sendable (Double) -> Void) async throws {
        try Task.checkCancellation()
        guard !files.contains(model) else { return }
        let artifact = model.artifact
        try await ModelDownload.fetch(
            source: artifact.source, size: artifact.bytes, cellular: cellular, progress: progress
        ) { [files] temporary in
            try files.install(temporary, as: model)
        }
    }
}

@MainActor
@Observable
final class GigaAMDownloads {
    static let shared = GigaAMDownloads()
    private let files: GigaAMFiles
    private let installer: GigaAMInstaller
    private let keyboard: GigaAMFiles?
    private let settings: LanguageSettings
    @ObservationIgnored private var task: Task<Void, Never>?
    @ObservationIgnored private var generation = UUID()
    private(set) var installed = Set<GigaAMModel>()
    private(set) var fileRevision = 0
    private(set) var downloading: GigaAMModel?
    private(set) var progress = 0.0
    private(set) var failedDownload: GigaAMModel?
    private(set) var errorMessage: String?
    private(set) var preparingKeyboard = false
    private(set) var keyboardDevEnabled = false
    var canShareDev: Bool { keyboard != nil }

    init(
        files: GigaAMFiles = GigaAMFiles(),
        keyboard: GigaAMFiles? = .keyboard,
        settings: LanguageSettings = LanguageSettings()
    ) {
        self.files = files
        self.keyboard = keyboard
        self.settings = settings
        installer = GigaAMInstaller(files: files)
        refresh()
    }

    func refresh() {
        installed = Set(GigaAMModel.allCases.filter(files.contains))
        keyboardDevEnabled = settings.keyboardDevEnabled && keyboard?.contains(.developer) == true
        fileRevision &+= 1
    }

    #if DEBUG
    /// Snapshot scenes: Dev on this iPhone, without its files.
    func applyFixture(verifyingCopy: Bool) {
        installed = [.developer]
        keyboardDevEnabled = true
        preparingKeyboard = verifyingCopy
    }
    #endif

    func setKeyboardDev(_ enabled: Bool) async {
        guard !preparingKeyboard, downloading == nil, let keyboard else { return }
        preparingKeyboard = true
        defer {
            preparingKeyboard = false
            refresh()
        }
        errorMessage = nil
        failedDownload = nil
        do {
            if enabled {
                try await installer.publishDeveloper(to: keyboard)
                settings.keyboardDevEnabled = true
            } else {
                try disableKeyboardDev()
            }
        } catch {
            errorMessage = enabled
                ? String(localized: "Couldn’t prepare GigaAM Dev for the keyboard. Check free space and try again.")
                : String(localized: "Couldn’t remove GigaAM. Try again.")
        }
    }

    private func disableKeyboardDev() throws {
        settings.keyboardDevEnabled = false
        keyboardDevEnabled = false
        try keyboard?.remove(.developer)
    }

    func start(_ model: GigaAMModel, cellular: Bool) {
        guard task == nil, !preparingKeyboard, !files.contains(model) else { return }
        errorMessage = nil
        failedDownload = nil
        downloading = model
        progress = 0
        let id = UUID()
        generation = id
        task = Task { [self] in
            defer {
                refresh()
                downloading = nil
                task = nil
            }
            do {
                try await installer.download(model, cellular: cellular) { [weak self] fraction in
                    Task { @MainActor in
                        guard let self, self.generation == id, self.downloading == model else { return }
                        self.progress = max(self.progress, fraction)
                    }
                }
            } catch {
                guard !Task.isCancelled else { return }
                failedDownload = model
                errorMessage = ModelDownload.networkMessage(for: error, cellular: cellular)
                    ?? (error as? GigaAMError)?.errorDescription ?? GigaAMError.download.errorDescription
            }
        }
    }

    func cancel() {
        task?.cancel()
    }

    func remove(_ model: GigaAMModel) {
        guard !preparingKeyboard else { return }
        defer { refresh() }
        failedDownload = nil
        do {
            if model == .developer { try disableKeyboardDev() }
            try files.remove(model)
            errorMessage = nil
        } catch {
            errorMessage = String(localized: "Couldn’t remove GigaAM. Try again.")
        }
    }
}
