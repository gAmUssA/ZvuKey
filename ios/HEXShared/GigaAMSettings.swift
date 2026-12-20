import Foundation

/// Stable App Group IDs. The keyboard experiment supports only developer.
nonisolated enum GigaAMModel: String, CaseIterable, Sendable {
    case multilingual = "gigaam"
    case developer = "gigaam-dev"

    var name: String {
        switch self {
        case .multilingual: "GigaAM Multilingual v2"
        case .developer: "GigaAM Dev"
        }
    }
}

nonisolated struct GigaAMChoice: Equatable, Sendable {
    let model: GigaAMModel
    /// Used for formatting. Both models recognize mixed speech without a language hint.
    let language: String
}
