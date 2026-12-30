import Foundation

@MainActor @Observable
final class TinyASRDownload {
    static let shared = TinyASRDownload()
    let installer: TinyASRInstaller?
    let settings: TinyASRSettings
    private(set) var progress: Double?
    private(set) var message: String?
    private(set) var installed = false
    private(set) var hasFiles = false
    private(set) var language: TinyASRLanguage?
    private(set) var activeLanguage: TinyASRLanguage?
    private var damaged = false
    var needsRepair: Bool { !installed && installer?.pack.exists == true }
    var paused: Bool { language != nil && activeLanguage == nil }
    @ObservationIgnored private var task: Task<Void, Never>?
    @ObservationIgnored private var generation = UUID()

    init(pack: TinyASRPack? = .shared, settings: TinyASRSettings = .init()) {
        installer = pack.map(TinyASRInstaller.init(pack:))
        self.settings = settings
        refresh()
    }

    func refresh() {
        installed = !damaged && installer?.pack.hasFiles == true
        hasFiles = installer?.hasFiles == true
        language = settings.language
        activeLanguage = settings.active(hasFiles: installed)
    }

    func checkFiles() async {
        refresh()
        guard let installer, task == nil, installer.pack.hasFiles else { return }
        let id = generation
        do {
            try await installer.verify()
            guard !Task.isCancelled, generation == id else { return }
            damaged = false
        } catch {
            guard !Task.isCancelled, generation == id else { return }
            damaged = true
            settings.loadGuard.setAside()
        }
        refresh()
    }

    func select(_ choice: TinyASRLanguage?) {
        if choice != nil {
            guard #available(iOS 26.0, *), !damaged, task == nil,
                  installer?.pack.hasFiles == true, settings.allowsSelection else { return }
            settings.loadGuard.forget()
        }
        settings.language = choice
        refresh()
    }

    func start(cellular: Bool) {
        guard let installer, task == nil, !installer.pack.exists else { return }
        damaged = false
        select(nil)
        message = nil
        progress = 0
        let id = UUID()
        generation = id
        task = Task { [self] in
            defer {
                progress = nil
                task = nil
                refresh()
            }
            do {
                try await installer.download(cellular: cellular) { [weak self] fraction in
                    Task { @MainActor in
                        guard let self, self.generation == id, let old = self.progress else { return }
                        self.progress = max(old, fraction)
                    }
                }
            } catch {
                guard !Task.isCancelled else { return }
                switch error {
                case CocoaError.fileWriteOutOfSpace:
                    message = String(localized: "Free up space on this iPhone, then try again.")
                case is TinyASRError:
                    message = String(localized: "TinyASR Lite couldn’t be verified. Download it again.")
                default:
                    message = String(localized: "Couldn’t download TinyASR Lite. Check your connection and try again.")
                }
            }
        }
    }

    func cancel() {
        task?.cancel()
    }

    func remove() {
        guard let installer, task == nil else { return }
        generation = UUID()
        select(nil)
        message = nil
        do {
            try installer.remove()
            damaged = false
        } catch {
            message = String(localized: "TinyASR Lite is off. Couldn’t remove all files. Try again.")
        }
        refresh()
    }
}
