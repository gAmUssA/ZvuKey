import XCTest
@testable import HEX

final class RussianTransliteratorTests: XCTestCase {
    private func render(_ input: String) throws -> String {
        var composer = RussianTransliterator()
        var output = ""
        for key in input {
            let preview = try XCTUnwrap(composer.preview(String(key), after: output.last))
            let change = try XCTUnwrap(composer.type(String(key), after: output.last))
            XCTAssertEqual(preview.replaced, change.replaced)
            XCTAssertEqual(preview.inserted, change.inserted)
            XCTAssertTrue(output.hasSuffix(change.replaced))
            output.removeLast(change.replaced.count)
            output += change.inserted
        }
        return output
    }

    func testEntireRussianAlphabetAndCase() throws {
        let keys = "a b v g d e yo zh z i j k l m n o p r s t u f kh ts ch sh shch '' y ' eh yu ya"
        let letters = try keys.split(separator: " ").map { try render(String($0)) }.joined()
        XCTAssertEqual(letters, "абвгдеёжзийклмнопрстуфхцчшщъыьэюя")
        for (latin, russian) in [
            ("privet", "привет"), ("Shkola", "Школа"), ("zhuk", "жук"), ("chay", "чай"),
            ("shchuka", "щука"), ("SHCHUKA", "ЩУКА"), ("schyot", "счёт"), ("schast'e", "счастье"),
            ("yozh", "ёж"), ("Ya", "Я"), ("Yuliya", "Юлия"), ("tsvet", "цвет"),
            ("pod''ezd", "подъезд"), ("zhizn'", "жизнь"), ("ehkran", "экран"),
            ("russkiy", "русский"), ("khorosho", "хорошо"), ("ty", "ты"),
            ("my", "мы"), ("moy", "мой"), ("yezh", "еж")
        ] {
            XCTAssertEqual(try render(latin), russian, latin)
        }
    }

    func testOnlyTheActiveCombinationCanBeRevised() throws {
        var composer = RussianTransliterator()
        XCTAssertNil(composer.type(".", after: nil))
        for (key, expected) in [("S", "С"), ("h", "Ш"), ("c", "Шц"), ("h", "Щ")] {
            let step = try XCTUnwrap(composer.type(key, after: nil))
            XCTAssertEqual(step.inserted, expected)
        }
        for expected in ["Шц", "Ш", "С", ""] {
            XCTAssertEqual(composer.backspace(), expected)
        }
        XCTAssertNil(composer.backspace())
        _ = composer.type("s", after: nil)
        XCTAssertEqual(composer.type("a", after: "с")?.replaced, "")
        XCTAssertEqual(composer.backspace(), "")
        XCTAssertNil(composer.backspace())
    }

    func testHintsMatchEveryPossibleNextLetter() throws {
        for prefix in ["", "s", "S", "sh", "Shc", "z", "c", "K", "t", "y", "Y", "e", "'", "a"] {
            var composer = RussianTransliterator()
            for key in prefix { _ = composer.type(String(key), after: composer.text.last) }
            let previous = composer.text.last
            for uppercase in [true, false] {
                let hints = composer.hints(after: previous, uppercase: uppercase)
                XCTAssertEqual(hints.count, 27)
                for (key, label) in hints {
                    let edit = try XCTUnwrap(composer.preview(key, after: previous, uppercase: uppercase))
                    XCTAssertEqual(label, String(edit.inserted.suffix(1)), "\(prefix) + \(key)")
                }
            }
        }
    }
}
