import Foundation

nonisolated struct RussianGrammarInstaller: RussianPackInstaller {
    typealias Pack = RussianGrammarPack

    static let kind = RussianPackKind.grammar
    let pack: Pack
    static let source = URL(
        string: "https://github.com/gAmUssA/ZvuKey/releases/download/ru-grammar-v1/ZvuKey-Russian-v1.zip"
    )!
    static let requiredSpace: Int64 = 300_000_000

    func download(cellular: Bool, progress: @escaping @Sendable (Double) -> Void) async throws {
        try checkSpace()
        try await ModelDownload.fetch(
            source: Self.source, size: Pack.archive.bytes, cellular: cellular, progress: progress, install: install
        )
    }

    func install(_ archive: URL) throws {
        guard try Pack.archive.matches(archive) else { throw Pack.Failure.integrity }
        defer { discardStaging() }
        try prepare()
        try CleanupV3Archive.unpack(
            archive: archive, destination: staging, roots: Array(Pack.files.keys),
            limits: .init(entries: Pack.files.count, bytes: 161_000_000)
        )
        try commit()
    }
}
