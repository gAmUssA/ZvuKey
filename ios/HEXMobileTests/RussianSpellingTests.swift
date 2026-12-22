import SwiftUI
import Testing
@testable import HEX

struct RussianSpellingTests {
    @Test @MainActor func choiceRowsLeaveSpaceForTheOriginalOnSmallPhones() {
        for words in [
            ["корова", "Карпова", "какова"],
            ["пожалуйста", "пожаловать", "пожаловаться"]
        ] {
            let result = QuickFixChecker.Result(correction: words[0], source: .russianSpelling, choices: words)
            for compact in [false, true] {
                let row = QuickFixChoices(result: result, compact: compact, preview: { _ in })
                    .dynamicTypeSize(.large)
                let host = UIHostingController(rootView: row)
                // A 320 pt keyboard with 16 pt padding on both sides.
                let size = host.sizeThatFits(in: CGSize(width: 288, height: 200))
                #expect(size.width <= 288)
                #expect((44...54).contains(size.height))
            }
        }
    }

    @Test(arguments: [
        ("малако", "молоко"), ("сабака", "собака"), ("превет", "привет"),
        ("пожалуста", "пожалуйста"), ("карова", "корова"), ("чесный", "честный"),
        ("Телефно", "Телефон"), ("Ушол!", "Ушёл!"), ("Спосибо.", "Спасибо."),
        ("времмя", "время"), ("празник", "праздник")
    ])
    func offersCorrections(_ original: String, _ expected: String) async {
        let result = await QuickFixChecker { _, _ in
            Issue.record("A single Russian word should stay in the spelling checker")
            return nil
        }.check(original)
        #expect(result.source == .russianSpelling)
        #expect(result.choices.contains(expected))
        #expect(result.correction == result.choices.first)
        #expect((1...3).contains(result.choices.count))
        #expect(Set(result.choices).count == result.choices.count)
    }

    @Test(arguments: ["молоко", "привет", "учиться", "Яблоко", "хорошооо", "собаКа", "СПС",
                      "сабакa", "http://сабака.рф", "сабака1", "дуже гарний", "каваї", "🐕",
                      "крутяк", "удалёнка", "зумчик", "щасик", "задеплоил"])
    func avoidsValidWordsAndOtherScripts(_ original: String) async {
        let result = await QuickFixChecker { _, _ in nil }.check(original)
        #expect(result.correction == nil)
        #expect(result.choices.isEmpty)
    }

    @Test func canRankWithoutIOSGuesses() async throws {
        let bundled = await RussianSpelling.bundled()
        let spelling = try #require(bundled)
        #expect(spelling.ranked("малако").first?.word == "молоко")
        #expect(spelling.ranked("чесный").first?.word == "честный")
        #expect(spelling.ranked("карова").first?.word == "корова")
        #expect(spelling.ranked("щастье").first?.word == "счастье")
        #expect(spelling.ranked("сонце").first?.word == "солнце")
        #expect(spelling.ranked("серце").first?.word == "сердце")
        #expect(spelling.ranked("привет").isEmpty)
        #expect(spelling.ranked("привееет").isEmpty)
        #expect(spelling.ranked("я").isEmpty)
    }
}
