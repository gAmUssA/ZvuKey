import Foundation

nonisolated struct RussianGrammarPack: RussianModelPack {
    static let version = "ru-grammar-v1"
    static let archive = ModelFilePin(
        bytes: 102_449_662, sha256: "3bcef150c0339d86e3b184f8bbcdf3d331150c70c2f168e7e4d65028e2dd5076"
    )
    static let files: [String: ModelFilePin] = [
        "model.ort": .init(
            bytes: 136_125_584, sha256: "648dea6cafbd8432460087a8c8872069bd6002a559c242e241fc4e1d0e5bcf29"
        ),
        "pieces.dat": .init(
            bytes: 2_870_998, sha256: "448d7e0e46bce2254a7a55aeda96a385243fb4656c565862783716c5ea55789b"
        ),
        "verbs.dat": .init(
            bytes: 9_548_915, sha256: "b827d846fbe8b38047b41212300caf8df570658e7e39b6be6c6685acfa3adc88"
        ),
        "morphology.dat": .init(
            bytes: 11_508_764, sha256: "ba0d0a1ab7a4772ddf2071f5e2259aad45896f55bbcdb41695fde2ca8b066b13"
        ),
        "edits.json": .init(
            bytes: 25_297, sha256: "e3e3964af0c1656bc3098c67dad2bd4100517a546f5168d48eebfcaf96e88af5"
        ),
        "NOTICE.txt": .init(
            bytes: 14_675, sha256: "d66a21f1f82090349a17008c03d22df4d16dd454242742ceefd96f31a2055a50"
        )
    ]

    let directory: URL
    var model: URL { directory.appending(path: "model.ort") }
}
