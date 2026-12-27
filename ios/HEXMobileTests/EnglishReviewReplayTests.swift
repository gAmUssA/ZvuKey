import Foundation
import Testing
@testable import HEX

/// The spelling benchmark uses synthetic clips only. Keep decoded text in memory
/// and report the effect of accepting every offer, including partial corrections.
struct EnglishReviewReplayTests {
    private static let clips = ProcessInfo.processInfo.environment["ZVUKEY_ENGLISH_REVIEW_CLIPS"]

    private enum Group: String, Decodable, CaseIterable {
        case request, varied, control, english, stress
    }

    private struct Prompt: Decodable {
        let group: Group
        let reference: String
    }

    private struct Score: Equatable {
        var clips = 0
        var empty = 0
        var audibleEmpty = 0
        var original = 0
        var offers = 0
        var accepted = 0
        var lost = 0

        mutating func add(reference: String, text: String, suggestion: String?) {
            func words(_ phrase: String) -> [Substring] {
                phrase.lowercased().split { !$0.isLetter }
            }
            clips += 1
            if text.isEmpty { empty += 1 }
            if suggestion != nil { offers += 1 }
            let expected = words(reference)
            let before = words(text) == expected
            let after = words(suggestion ?? text) == expected
            if before { original += 1 }
            if after { accepted += 1 }
            if before, !after { lost += 1 }
        }
    }

    @Test func countMissesPartialOffersAndLostMatches() {
        var score = Score()
        let reference = "Open the browser."
        score.add(reference: reference, text: "", suggestion: nil)
        score.add(reference: reference, text: "Опен зе браузер.", suggestion: "Open the browser")
        score.add(reference: reference, text: "Опен зе Browsers.", suggestion: "Open the Browsers.")
        score.add(reference: reference, text: "open THE browser!", suggestion: nil)
        #expect(score == Score(clips: 4, empty: 1, original: 1, offers: 2, accepted: 2, lost: 0))
        score.add(reference: reference, text: reference, suggestion: "Close the browser.")
        #expect(score.lost == 1)
    }

    @Test(.enabled(if: Self.clips != nil))
    func compareEnglishSpelling() async throws {
        let root = try URL(fileURLWithPath: #require(Self.clips), isDirectory: true)
        let models = try #require(ProcessInfo.processInfo.environment["ZVUKEY_GIGAAM_FIXTURES"])
        let data = try Data(contentsOf: root.appending(path: "review.json"))
        let prompts = try JSONDecoder().decode([Prompt].self, from: data)
        let counts = Dictionary(grouping: prompts, by: \.group).mapValues(\.count)
        try #require(counts == [.request: 36, .varied: 144, .control: 84, .english: 12, .stress: 12])
        let folder = URL(fileURLWithPath: models, isDirectory: true)
        for name in ["gigaam", "gigaam-dev", "keyboard-dev"] {
            try await evaluate(name, folder: folder, root: root, prompts: prompts)
        }
    }

    private func evaluate(_ name: String, folder: URL, root: URL, prompts: [Prompt]) async throws {
        let guardName = "englishReviewReplay"
        defer { ParakeetLoadGuard(model: guardName).forget() }
        let decode = try await DictationComparisonTests.recognizer(name, folder: folder, guardName: guardName)
        var scores: [Group: Score] = [:]
        for (index, prompt) in prompts.enumerated() {
            let raw: String
            do {
                raw = try await decode(root.appending(path: String(format: "review-%03d.wav", index)))
            } catch GigaAMError.audibleEmpty {
                scores[prompt.group, default: Score()].audibleEmpty += 1
                raw = ""
            } catch GigaAMError.noSpeech {
                raw = ""
            }
            let english = await Self.format(raw, language: "en-US")
            let russian = await Self.format(raw, language: "ru-RU")
            let sameOffer = english.suggestion == russian.suggestion
            #expect(sameOffer, "\(name) clip \(index)")
            scores[prompt.group, default: Score()].add(
                reference: prompt.reference, text: english.text, suggestion: english.suggestion
            )
        }
        for group in Group.allCases {
            let score = try #require(scores[group])
            print("\(name) \(group) \(score)")
            #expect(score.empty < score.clips)
            #expect(score.lost == 0)
            if group == .control || group == .english { #expect(score.offers == 0) }
            if group == .request, score.original + score.empty < score.clips {
                #expect(score.accepted > score.original)
            }
        }
    }

    static func format(_ raw: String, language: String) async -> (text: String, suggestion: String?) {
        let mode = RussianReviewSettings.Mode(developerTerms: true, englishSpelling: true)
        let prefs = DictationPipeline.Preferences(style: .polished, russianReview: mode)
        let stages = await DictationPipeline(preferences: prefs, language: language).run(raw)
        let text = TranscriptFormatter.insertionText(for: stages.formatted, beforeContext: "", afterContext: nil)
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard let options = prefs.reviewOptions(for: stages, language: language, local: true) else {
            return (text, nil)
        }
        let checker = QuickFixChecker(russian: RussianGrammar(pack: nil)) { _, _ in
            Issue.record("Dictation review called the generator")
            return nil
        }
        let result = await checker.reviewDictation(text, options: options)
        return (text, result?.source == .englishDictation ? result?.correction : nil)
    }
}
