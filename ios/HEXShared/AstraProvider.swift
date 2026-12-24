import Foundation

/// A relay offers names and opaque identifiers. It cannot supply a new host,
/// request headers, a credential or an arbitrary path to the keyboard.
nonisolated struct AstraProvider: Codable, Equatable, Identifiable, Sendable {
    let id: String
    let name: String
    let context: Bool

    static let legacy = Self(id: "legacy", name: "Astra (OpenAI)", context: true)
    var engineName: String { self == .legacy ? "Astra" : name }

    var valid: Bool {
        self == .legacy || (id.wholeMatch(of: /[0-9a-f]{32}/) != nil && Self.acceptsName(name))
    }

    static func acceptsName(_ name: String) -> Bool {
        name.wholeMatch(of: /[A-Za-z0-9][A-Za-z0-9 .()+_-]{0,39}/) != nil
            && !name.hasSuffix(" ") && name.lowercased() != legacy.name.lowercased()
    }

    func url(on relay: URL) -> URL {
        self == .legacy ? relay : relay.appendingPathComponent("providers").appendingPathComponent(id)
    }

    static func decodeList(_ data: Data) throws -> [Self] {
        struct List: Decodable { let providers: [AstraProvider] }
        guard data.count <= 4096 else { throw URLError(.dataLengthExceedsMaximum) }
        let list = try JSONDecoder().decode(List.self, from: data).providers
        guard (1...9).contains(list.count), list.allSatisfy(\.valid),
              Set(list.map(\.id)).count == list.count,
              Set(list.map { $0.name.lowercased() }).count == list.count
        else { throw URLError(.cannotParseResponse) }
        return list
    }
}
