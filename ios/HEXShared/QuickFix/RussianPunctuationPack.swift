import Foundation

/// RUPunct Small is downloaded separately from the grammar pack. The app stores its
/// embedding as external ONNX data so the keyboard can map those 25 MiB read-only.
nonisolated struct RussianPunctuationPack: RussianModelPack {
    static let version = "ru-punctuation-v1"
    static let files: [String: ModelFilePin] = [
        "labels.onnx": .init(
            bytes: 3_105_372, sha256: "9a21a3fb103f280e142d099eb68f66312a2c61b5831a78ba0c147a60fa0a1378"
        ),
        "vectors": .init(
            bytes: 26_154_336, sha256: "8cb00d572747f5ee42685cd53f49a574ff9d459da2b81b15fff851292dd47f94"
        ),
        "pieces.dat": .init(
            bytes: 1_824_017, sha256: "f921c4b6e94742a5040ad15f6c5e6cbbea50cb2dc1c09a60b81f091a5f831c30"
        )
    ]

    let directory: URL
}
