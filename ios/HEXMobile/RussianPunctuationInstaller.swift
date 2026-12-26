import Foundation

nonisolated struct RussianPunctuationInstaller: RussianPackInstaller {
    typealias Pack = RussianPunctuationPack
    static let kind = RussianPackKind.punctuation
    let pack: Pack
    static let requiredSpace: Int64 = 80_000_000

    private static let model = ModelFilePin(
        bytes: 29_259_673, sha256: "b105da023474d98aa13ba18953ae67b04b17bd0595034bc06030c17536893933"
    )
    private static let vocabulary = ModelFilePin(
        bytes: 1_080_667, sha256: "f056a69b097422652053bf87565c35543e5d81540ca4b7dddd28de4157a969e0"
    )

    static var downloadBytes: Int64 { model.bytes + vocabulary.bytes }

    func download(cellular: Bool, progress: @escaping @Sendable (Double) -> Void) async throws {
        try checkSpace()
        defer { discardStaging() }
        try prepare()
        let model = URL(string: "https://huggingface.co/ekhodzitsky/rupunct-small-onnx/resolve/" +
            "c4a35be7e4a413cdfb08427db75b621b571569c9/rupunct_small_int8.onnx")
        let vocab = URL(string: "https://huggingface.co/RUPunct/RUPunct_small/resolve/" +
            "97aa9196b313e931424a5401fa42bc69dd15acd9/vocab.txt")
        guard let model, let vocab else { throw URLError(.badURL) }
        let first = Double(Self.vocabulary.bytes) / Double(Self.downloadBytes)
        try await ModelDownload.fetch(
            source: vocab, size: Self.vocabulary.bytes, cellular: cellular,
            progress: { progress(first * $0) }, install: makeIndex
        )
        try await ModelDownload.fetch(
            source: model, size: Self.model.bytes, cellular: cellular,
            progress: { progress(first + (1 - first) * $0) }, install: splitEmbedding
        )
        try commit()
    }

    /// Index original WordPiece IDs once in the app. The keyboard binary-searches
    /// the mapped table instead of building an 83,828-entry dictionary per review.
    func makeIndex(_ file: URL) throws {
        guard try Self.vocabulary.matches(file) else { throw Pack.Failure.integrity }
        let data = try Data(contentsOf: file)
        let words = data.split(separator: 10)
        guard words.count == 83_828 else { throw Pack.Failure.integrity }
        let sorted = words.indices.sorted { words[$0].lexicographicallyPrecedes(words[$1]) }
        var index = Data()
        var entries = Data()
        func append(_ value: Int) {
            withUnsafeBytes(of: UInt32(value).littleEndian) { index.append(contentsOf: $0) }
        }
        append(sorted.count)
        for id in sorted {
            try Task.checkCancellation()
            append(entries.count)
            entries.append(words[id])
            entries.append(0)
            entries.append(contentsOf: String(id).utf8)
        }
        append(entries.count)
        index.append(entries)
        try index.write(to: staging.appending(path: "pieces.dat"))
    }

    /// This layout belongs only to the pinned INT8 export. Turn the embedding's
    /// TensorProto.raw_data into external_data so ONNX Runtime can map it in place.
    /// Both resulting files and the index have independent pins checked at commit.
    func splitEmbedding(_ file: URL) throws {
        guard try Self.model.matches(file) else { throw Pack.Failure.integrity }
        let source = try Data(contentsOf: file, options: .mappedIfSafe)
        guard source.count == Self.model.bytes else { throw Pack.Failure.integrity }
        let graphSize = 25..<29
        let tensorSize = 139_013..<139_017
        let rawField = 139_076..<139_081
        let vectors = rawField.upperBound..<26_293_417
        try source[vectors].write(to: staging.appending(path: "vectors"))
        try Task.checkCancellation()

        var tensor = Data(source[tensorSize.upperBound..<rawField.lowerBound])
        tensor.append(Self.externalEntry("location", "vectors"))
        tensor.append(Self.externalEntry("length", String(vectors.count)))
        tensor.append(contentsOf: [0x70, 1]) // TensorProto.data_location = EXTERNAL
        guard tensor.count == 102 else { throw Pack.Failure.integrity }
        var graph = Data(source[..<graphSize.lowerBound])
        // New GraphProto length, 3,105,306 bytes, as a protobuf varint.
        graph.append(contentsOf: [0x9a, 0xc4, 0xbd, 0x01])
        graph.append(source[graphSize.upperBound..<tensorSize.lowerBound])
        graph.append(UInt8(tensor.count))
        graph.append(tensor)
        graph.append(source[vectors.upperBound...])
        try graph.write(to: staging.appending(path: "labels.onnx"))
    }

    /// Both constant ONNX key/value entries have single-byte lengths.
    private static func externalEntry(_ key: String, _ value: String) -> Data {
        var entry = Data([0x6a, UInt8(4 + key.utf8.count + value.utf8.count), 0x0a, UInt8(key.utf8.count)])
        entry.append(contentsOf: key.utf8)
        entry.append(contentsOf: [0x12, UInt8(value.utf8.count)])
        entry.append(contentsOf: value.utf8)
        return entry
    }
}
