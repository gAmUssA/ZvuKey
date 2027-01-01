import Foundation
import Observation

typealias RussianGrammarDownload = RussianPackDownload<RussianGrammarInstaller>
typealias RussianPunctuationDownload = RussianPackDownload<RussianPunctuationInstaller>

@MainActor
enum RussianDownloads {
    static let grammar = RussianGrammarDownload(pack: .shared)
    static let punctuation = RussianPunctuationDownload(pack: .shared)
}

@Observable
@MainActor
final class RussianPackDownload<Installer: RussianPackInstaller> {
    private let pack: Installer.Pack?
    var kind: RussianPackKind { Installer.kind }
    @ObservationIgnored private var task: Task<Void, Never>?
    @ObservationIgnored private var generation = UUID()
    private(set) var progress: Double?
    private(set) var message: String?
    private(set) var installed = false
    private(set) var hasFiles = false
    private(set) var fileRevision = 0
    var available: Bool { pack != nil }

    init(pack: Installer.Pack?) {
        self.pack = pack
        refresh()
    }

    func refresh() {
        guard let pack else { return }
        installed = pack.installedID != nil
        hasFiles = FileManager.default.fileExists(atPath: pack.directory.path)
        fileRevision &+= 1
    }

    func start(cellular: Bool) {
        guard task == nil, let pack else { return }
        progress = 0
        message = nil
        let id = UUID()
        generation = id
        task = Task { [self] in
            defer {
                refresh()
                progress = nil
                task = nil
            }
            do {
                try await Installer(pack: pack).download(cellular: cellular) { [weak self] fraction in
                    Task { @MainActor in
                        guard let self, self.generation == id, let current = self.progress else { return }
                        self.progress = max(current, fraction)
                    }
                }
            } catch {
                guard !Task.isCancelled else { return }
                if let reason = ModelDownload.networkMessage(for: error, cellular: cellular) {
                    message = reason
                    return
                }
                switch error {
                case RussianPackError.storage:
                    message = kind == .grammar
                        ? String(localized: "Free up 300 MB to install Russian grammar.")
                        : String(localized: "Free up 80 MB to install Russian punctuation.")
                case RussianPackError.integrity:
                    message = kind == .grammar
                        ? String(localized: "The grammar pack failed verification. Try downloading it again.")
                        : String(localized: "The punctuation pack failed verification. Try downloading it again.")
                default:
                    message = kind == .grammar
                        ? String(localized: "Couldn’t install Russian grammar. Check your connection and free space.")
                        : String(localized: """
                            Couldn’t install Russian punctuation. Check your connection and free space.
                            """)
                }
            }
        }
    }

    func cancel() {
        task?.cancel()
    }

    func remove() {
        guard task == nil, let pack else { return }
        message = nil
        do {
            try Installer(pack: pack).remove()
        } catch {
            message = kind == .grammar
                ? String(localized: "Couldn’t remove Russian grammar. Try again.")
                : String(localized: "Couldn’t remove Russian punctuation. Try again.")
        }
        refresh()
    }
}
