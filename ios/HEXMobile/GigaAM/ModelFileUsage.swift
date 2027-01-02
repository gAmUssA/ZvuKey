import Foundation

/// Count only ZvuKey's published model folders. Separate copies may share disk blocks.
nonisolated struct ModelFileUsage: Equatable, Sendable {
    enum Item: String, Sendable {
        case appDev, keyboardDev, multilingual, grammar, punctuation
        case english, ultra, tinyASR, rumble, compactUltra
    }

    struct Entry: Identifiable, Equatable, Sendable {
        let id: Item
        let bytes: Int64
        let incomplete: Bool
    }

    let entries: [Entry]
    let hasUnavailableFiles: Bool

    var bytes: Int64 { entries.reduce(0) { $0 + $1.bytes } }
    var isSubtotal: Bool { hasUnavailableFiles || entries.contains(where: \.incomplete) }

    @concurrent
    static func current() async -> Self {
        measure(
            app: GigaAMFiles(), keyboard: .keyboard, grammar: .shared, punctuation: .shared,
            speechRoot: SpeechModelStore.root, includingCompact: CompactUltraModel.included
        )
    }

    static func measure(
        app: GigaAMFiles, keyboard: GigaAMFiles?, grammar: RussianGrammarPack?, punctuation: RussianPunctuationPack?,
        speechRoot: URL? = nil, includingCompact: Bool = false
    ) -> Self {
        var inventory = Inventory()
        inventory.add(.appDev, .developer, from: app)
        inventory.add(.keyboardDev, .developer, from: keyboard)
        inventory.add(.multilingual, .multilingual, from: app)
        if let speechRoot { inventory.addSpeech(at: speechRoot, includingCompact: includingCompact) }
        inventory.add(.grammar, pack: grammar)
        inventory.add(.punctuation, pack: punctuation)
        return Self(entries: inventory.entries, hasUnavailableFiles: inventory.unavailable)
    }
}

private extension ModelFileUsage {
    struct Inventory {
        var entries: [Entry] = []
        var unavailable = false
        private var seen: [any NSObjectProtocol] = []

        mutating func addSpeech(at root: URL, includingCompact: Bool) {
            guard canRead(root) else { return }
            let english = root.appending(path: SpeechModelStore.parakeetV2Folder)
            let ultra = root.appending(path: SpeechModelStore.parakeetUltraFolder)
            let tiny = TinyASRPack(root: root)
            let rumble = RumblePack(root: root)
            addFolder(.english, english) { SpeechModelStore.isComplete(english) }
            addFolder(.ultra, ultra) { SpeechModelStore.isComplete(ultra) }
            addFolder(.tinyASR, tiny.directory) { tiny.hasFiles }
            addFolder(.rumble, rumble.directory) { rumble.hasFiles }
            if includingCompact {
                addFolder(.compactUltra, CompactUltraModel.directory(in: root)) {
                    CompactUltraModel.installedEncoder(in: root) != nil
                }
            }
        }

        private mutating func addFolder(_ item: Item, _ root: URL, complete: () -> Bool) {
            guard canRead(root) else { return }
            var pending = [root]
            var total: Int64 = 0
            var incomplete = false
            while let directory = pending.popLast() {
                let listing = Result {
                    try FileManager.default.contentsOfDirectory(at: directory, includingPropertiesForKeys: nil)
                }
                guard case let .success(children) = listing else {
                    unavailable = true
                    incomplete = true
                    continue
                }
                for child in children where child.pathExtension != "partial" {
                    guard let info = metadata(child, keys: [.isDirectoryKey, .isSymbolicLinkKey]),
                          info.isSymbolicLink == false
                    else {
                        unavailable = true
                        incomplete = true
                        continue
                    }
                    if child.lastPathComponent.hasPrefix(".") { continue }
                    if info.isDirectory == true {
                        pending.append(child)
                    } else if let size = bytes(at: child) {
                        total += size
                    }
                }
            }
            guard total > 0 else { return }
            entries.append(Entry(id: item, bytes: total, incomplete: incomplete || !complete()))
        }

        mutating func add(_ item: Item, _ model: GigaAMModel, from files: GigaAMFiles?) {
            guard canRead(files?.directory), let files, let size = bytes(at: files.file(model)) else { return }
            entries.append(Entry(id: item, bytes: size, incomplete: size != model.artifact.bytes))
        }

        mutating func add<Pack: RussianModelPack>(_ item: Item, pack: Pack?) {
            guard canRead(pack?.directory), let pack else { return }
            var total: Int64 = 0
            for name in Pack.files.keys.sorted() {
                if let size = bytes(at: pack.directory.appending(path: name)) { total += size }
            }
            entries.append(Entry(id: item, bytes: total, incomplete: pack.installedID == nil))
        }

        private mutating func canRead(_ directory: URL?) -> Bool {
            guard let directory else {
                unavailable = true
                return false
            }
            guard let values = metadata(directory, keys: [.isDirectoryKey, .isSymbolicLinkKey]) else { return false }
            guard values.isDirectory == true, values.isSymbolicLink == false else {
                unavailable = true
                return false
            }
            return true
        }

        private mutating func bytes(at url: URL) -> Int64? {
            guard let values = metadata(url, keys: [
                .isRegularFileKey, .isSymbolicLinkKey, .fileResourceIdentifierKey, .fileSizeKey
            ]) else { return nil }
            guard values.isRegularFile == true, values.isSymbolicLink == false,
                  let id = values.fileResourceIdentifier, let size = values.fileSize
            else {
                unavailable = true
                return nil
            }
            // Count hard links only once. Identical contents in distinct files still count separately.
            guard !seen.contains(where: { $0.isEqual(id) }) else { return nil }
            seen.append(id)
            return Int64(size)
        }

        private mutating func metadata(_ url: URL, keys: Set<URLResourceKey>) -> URLResourceValues? {
            // Read fresh metadata without a trailing slash that could follow a directory symlink.
            let path = URL(filePath: url.path, directoryHint: .notDirectory)
            switch Result(catching: { try path.resourceValues(forKeys: keys) }) {
            case let .success(values):
                return values
            case .failure(CocoaError.fileReadNoSuchFile), .failure(CocoaError.fileNoSuchFile):
                return nil
            case .failure:
                unavailable = true
                return nil
            }
        }
    }
}
