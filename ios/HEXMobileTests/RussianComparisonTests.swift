import Foundation
import Testing
@testable import HEX

/// Manually replay the published synthetic examples without a network call or system generator.
/// Use a temporary pack so the installed keyboard and its user's settings stay untouched.
@Suite(.serialized)
struct RussianComparisonTests {
    private static let environment = ProcessInfo.processInfo.environment
    private static let fixtures = environment["ZVUKEY_COMPARE_RUSSIAN"]
    private let directory = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)

    private struct Sample: Decodable {
        let text: String
        let accepted: [String]?
        let review: Bool?
    }

    private func samples() throws -> [Sample] {
        let root = URL(fileURLWithPath: try #require(Self.fixtures), isDirectory: true)
        let data = try Data(contentsOf: root.appending(path: "russian.json"))
        let items = try JSONDecoder().decode([Sample].self, from: data)
        try #require(items.count == 641)
        try #require(Set(items.map(\.text)).count == items.count)
        try #require(items.count { $0.accepted != nil } == 257)
        let sentences = items.filter { RussianSentence($0.text) != nil }
        try #require(sentences.count == 421)
        try #require(sentences.count { $0.accepted != nil } == 202)
        return items
    }

    @Test(.enabled(if: Self.fixtures != nil))
    func englishSpellingLeavesRussianCorpusAlone() async throws {
        let items = try samples()
        let options = RussianReviewOptions(
            capitalize: true, endsWithPeriod: true, developerTerms: true, mayReplacePeriod: true,
            englishSpelling: .standard
        )
        for item in items {
            let review = EnglishDictationReview(item.text, options: options)
            #expect(await review?.checkedSuggestion() == nil, "\(item.text)")
        }
    }

    @Test(.enabled(if: Self.fixtures != nil))
    func compareQuickFix() async throws {
        let items = try samples()
        await check(items, pack: nil)
        if let archive = Self.environment["ZVUKEY_RUSSIAN_PACK"] {
            let installer = RussianGrammarInstaller(pack: .init(directory: directory))
            defer { try? installer.remove() }
            try installer.install(URL(fileURLWithPath: archive))
            await check(items, pack: installer.pack)
        }
    }

    private func check(_ items: [Sample], pack: RussianGrammarPack?) async {
        let checker = QuickFixChecker(russian: RussianGrammar(pack: pack)) { _, _ in nil }
        var exact = 0
        var sentences = 0
        var other = 0
        var changed = 0
        var messages = 0
        var mismatches = 0
        for sample in items {
            let correction = await checker.check(sample.text).correction
            if sample.text.last == ".", RussianSentence(sample.text) != nil {
                // Keep the reference set fixed. Compare each period-ended sentence with
                // its lowercase chat version, including cases where no edit is best.
                messages += 1
                let message = String(sample.text.dropLast()).lowercased()
                let expected = correction.map { ($0.last == "." ? String($0.dropLast()) : $0).lowercased() }
                let actual = await checker.check(message).correction
                if actual != expected { mismatches += 1 }
            }
            guard let proposal = correction, proposal != sample.text else { continue }
            if let accepted = sample.accepted {
                if accepted.contains(proposal) {
                    exact += 1
                    if RussianSentence(sample.text) != nil { sentences += 1 }
                } else {
                    other += 1
                }
            } else {
                changed += 1
            }
        }
        let path = pack == nil ? "basic" : "Proofbird"
        print("Quick Fix \(path) exact=\(exact)/257 other=\(other) changed=\(changed)/384")
        print("Quick Fix \(path) complete sentence matches=\(sentences)/202")
        print("Quick Fix \(path) chat matches=\(messages - mismatches)/\(messages)")
        #expect(messages == 376)
        #expect(mismatches == 0)
        #expect(exact >= (pack == nil ? 163 : 213))
        #expect(sentences >= (pack == nil ? 110 : 160))
        #expect(other <= (pack == nil ? 3 : 5))
        #expect(changed == 0)
    }

    @Test(.enabled(if: Self.fixtures != nil))
    func compareDictationReview() async throws {
        let root = URL(fileURLWithPath: try #require(Self.fixtures), isDirectory: true)
        let lines = try String(contentsOf: root.appending(path: "sentences.txt"), encoding: .utf8)
        let references = lines.split(separator: "\n").filter { $0.hasPrefix("ru|") }.map { String($0.dropFirst(3)) }
        let controls = try samples().filter { $0.review == true && $0.accepted == nil }.map(\.text)
        try #require(references.count == 12)
        try #require(controls.count == 199)
        await review(references, controls: controls, pack: nil)
        if let source = Self.environment["ZVUKEY_PUNCTUATION_FIXTURES"] {
            let installer = RussianPunctuationInstaller(pack: .init(directory: directory))
            defer { try? installer.remove() }
            try installer.installFixtures(from: URL(fileURLWithPath: source))
            await review(references, controls: controls, pack: installer.pack)
        }
    }

    private func review(_ references: [String], controls: [String], pack: RussianPunctuationPack?) async {
        let grammar = RussianGrammar(pack: nil, punctuation: pack)
        var preferences = DictationPipeline.Preferences(style: .polished)
        preferences.russianReview = .developer
        let pipeline = DictationPipeline(preferences: preferences, language: "ru-RU")
        var initial = 0
        var exact = 0
        var changed = 0
        for (index, phrase) in (references + controls).enumerated() {
            let control = index >= references.count
            let input = control ? phrase : phrase.lowercased().filter { !".,?!".contains($0) }
            let formatted = pipeline.format(input, language: "ru-RU")
            let stages = DictationPipeline.Stages(
                heard: input, fixed: input, spelled: input, tagged: input, cleaned: input, formatted: formatted
            )
            var output = formatted
            if let options = preferences.reviewOptions(for: stages, language: "ru-RU", local: true) {
                output = await grammar.review(formatted, options: options) ?? formatted
            }
            if control {
                if output != formatted { changed += 1 }
            } else {
                if formatted == phrase { initial += 1 }
                if output == phrase { exact += 1 }
            }
        }
        let path = pack == nil ? "basic" : "RUPunct"
        print("Dictation \(path) initial=\(initial)/12 exact=\(exact)/12 changed=\(changed)/199")
        #expect(initial >= 3)
        #expect(exact >= (pack == nil ? 11 : 12))
        #expect(changed == 0)
    }
}
