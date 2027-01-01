import Foundation

nonisolated protocol KeyboardPackInstaller: Sendable {
    var published: Bool { get }
    var ready: Bool { get }
    var hasFiles: Bool { get }
    func remove() throws
    func verify() async throws
    func download(cellular: Bool, progress: @escaping @Sendable (Double) -> Void) async throws
}

extension TinyASRInstaller: KeyboardPackInstaller {
    nonisolated var published: Bool { pack.exists }
    nonisolated var ready: Bool { pack.hasFiles }
}

extension RumbleInstaller: KeyboardPackInstaller {
    nonisolated var published: Bool { pack.exists }
    nonisolated var ready: Bool { pack.hasFiles }
}

@MainActor @Observable
final class KeyboardPackDownload {
    static let tiny = KeyboardPackDownload(.tinyASR)
    static let rumble = KeyboardPackDownload(.rumble)

    static var activeChoice: KeyboardPackChoice? {
        for download in [tiny, rumble] {
            if let language = download.activeLanguage {
                return KeyboardPackChoice(model: download.settings.model, language: language)
            }
        }
        return nil
    }

    let installer: (any KeyboardPackInstaller)?
    let settings: KeyboardPackSettings
    var name: String { settings.model.recognizer.name }
    private(set) var progress: Double?
    private(set) var message: String?
    private(set) var installed = false
    private(set) var hasFiles = false
    private(set) var language: KeyboardPackLanguage?
    private(set) var activeLanguage: KeyboardPackLanguage?
    private var damaged = false
    var needsRepair: Bool { !installed && installer?.published == true }
    var paused: Bool { language != nil && activeLanguage == nil }
    @ObservationIgnored private var task: Task<Void, Never>?
    @ObservationIgnored private var generation = UUID()

    init(_ model: KeyboardPack, root: URL? = nil, defaults: UserDefaults? = KeyboardBridge.sharedDefaults) {
        settings = KeyboardPackSettings(model, defaults: defaults)
        switch model {
        case .tinyASR:
            let pack = root.map(TinyASRPack.init(root:)) ?? .shared
            installer = pack.map(TinyASRInstaller.init(pack:))
        case .rumble:
            let pack = root.map(RumblePack.init(root:)) ?? .shared
            installer = pack.map(RumbleInstaller.init(pack:))
        }
        refresh()
    }

    func refresh() {
        installed = !damaged && installer?.ready == true
        hasFiles = installer?.hasFiles == true
        language = settings.language
        activeLanguage = settings.active(hasFiles: installed)
    }

    func checkFiles() async {
        refresh()
        guard let installer, task == nil, installer.ready else { return }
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

    func select(_ choice: KeyboardPackLanguage?) {
        if let choice {
            guard #available(iOS 26.0, *), settings.model.languages.contains(choice),
                !damaged, task == nil,
                installer?.ready == true, settings.allowsSelection
            else { return }
            settings.loadGuard.forget()
        }
        settings.language = choice
        refresh()
        if choice != nil, settings.defaults === KeyboardBridge.sharedDefaults {
            for other in [Self.tiny, Self.rumble] where other !== self { other.refresh() }
        }
    }

    func start(cellular: Bool) {
        guard let installer, task == nil, !installer.published else { return }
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
                if let reason = ModelDownload.networkMessage(for: error, cellular: cellular) {
                    message = reason
                    return
                }
                switch error {
                case CocoaError.fileWriteOutOfSpace:
                    message = String(localized: "Free up space on this iPhone, then try again.")
                case is any KeyboardPackFailure:
                    message = String(localized: "Couldn’t verify \(name). Download it again.")
                default:
                    message = String(localized: "Couldn’t download \(name). Check your connection and try again.")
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
            message = String(localized: "\(name) is off. Couldn’t remove all files. Try again.")
        }
        refresh()
    }
}
