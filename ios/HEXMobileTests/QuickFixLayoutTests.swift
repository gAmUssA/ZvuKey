@testable import HEX
import Testing

struct QuickFixLayoutTests {
    @Test(arguments: [
        ("Ghbdtn", "Привет", QuickFixLayout.standard),
        ("Privet", "Привет", .sherty),
        ("Priwet", "Привет", .verty),
        ("hello", "руддщ", .standard),
        ("GHBDTN, RFR LTKF? 42 👋", "ПРИВЕТ, КАК ДЕЛА? 42 👋", .standard),
        ("Yf 5!\nGhbdtn…", "На 5!\nПривет…", .standard),
        ("sh", "сч", .sherty),
        ("sh", "сх", .verty)
    ])
    func matchesBothDirections(latin: String, cyrillic: String, layout: QuickFixLayout) {
        let toRussian = QuickFixLayout.choices(for: latin).first { $0.layout == layout }
        let toEnglish = QuickFixLayout.choices(for: cyrillic).first { $0.layout == layout }
        #expect(toRussian?.text == cyrillic)
        #expect(toEnglish?.text == latin)
        #expect(toRussian?.direction == "QWERTY → \(layout.rawValue)")
        #expect(toEnglish?.direction == "\(layout.rawValue) → QWERTY")
    }

    @Test func everyKeyRoundTripsIncludingLettersThatMoveBetweenMaps() {
        let keys = "qwertyuiop asdfghjkl zxcvbnm"
        let options = QuickFixLayout.choices(for: keys)
        #expect(options.map(\.text) == [
            "йцукенгшщз фывапролд ячсмить",
            "яшертыуиоп асдфгчйкл зхцвбнм",
            "явертыуиоп асдфгхйкл зьцжбнм"
        ])
        for option in options {
            let back = QuickFixLayout.choices(for: option.text).first { $0.layout == option.layout }
            #expect(back?.text == keys)
        }
    }

    @Test func usesOnlyCompleteMaps() {
        #expect(QuickFixLayout.choices(for: "ж").map(\.layout) == [.verty])
        #expect(QuickFixLayout.choices(for: "ь").map(\.layout) == [.standard, .verty])
        #expect(QuickFixLayout.choices(for: String(repeating: "G", count: 240)).count == 3)
    }

    @Test(arguments: [
        "", "12!", "Ghbdtn Привет", "café", "яблоко ёж", "ъ", "жщ", "ї", "ghbdtn.com",
        "https://example.com", "hello@work", "abc_xyz", "hello\u{200B}", String(repeating: "g", count: 241)
    ])
    func refusesMixedUnsupportedAndLiteralText(_ text: String) {
        #expect(QuickFixLayout.choices(for: text).isEmpty)
    }
}
