import Testing
@testable import HEX

struct RussianSpellingTests {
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
