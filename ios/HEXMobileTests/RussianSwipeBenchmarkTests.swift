import QuartzCore
import XCTest
@testable import HEX

/// Synthetic messages with independent Latin spellings. Keep misses, including
/// out-of-vocabulary inflections, in the denominator on every layout.
@MainActor
final class RussianSwipeBenchmarkTests: XCTestCase {
    private static let messages = [
        ("доброе утро сегодня прекрасная погода", "dobroe utro segodnya prekrasnaya pogoda"),
        ("привет куда поедем после работы", "privet kuda poedem posle raboty"),
        ("давай завтра вместе выпьем кофе", "davay zavtra vmeste vypem kofe"),
        ("если хочешь можешь прийти раньше", "esli khochesh mozhesh priyti ranshe"),
        ("перед домом растёт большая ёлка", "pered domom rastyot bolshaya yolka"),
        ("через минуту буду возле метро", "cherez minutu budu vozle metro"),
        ("вчера нашёл интересную книгу дома", "vchera nashyol interesnuyu knigu doma"),
        ("спасибо очень рад тебя видеть", "spasibo ochen rad tebya videt"),
        ("вечером куплю хлеб молоко сыр", "vecherom kuplyu khleb moloko syr"),
        ("нужно проверить почту перед встречей", "nuzhno proverit pochtu pered vstrechey"),
        ("скоро закончится дождь выглянет солнце", "skoro zakonchitsya dozhd vyglyanet solntse"),
        ("хорошо что все уже собрались", "khorosho chto vse uzhe sobralis"),
        ("позвони мне когда будет время", "pozvoni mne kogda budet vremya"),
        ("счастье это когда рядом семья", "schaste ehto kogda ryadom semya"),
        ("открой пожалуйста окно здесь жарко", "otkroy pozhaluysta okno zdes zharko"),
        ("поезд приходит поздно ночью пятого", "poezd prikhodit pozdno nochyu pyatogo"),
        ("русский язык звучит красиво правда", "russkiy yazyk zvuchit krasivo pravda"),
        ("ребята играют около входа школы", "rebyata igrayut okolo vkhoda shkoly"),
        ("только сейчас заметил твоё сообщение", "tolko seychas zametil tvoyo soobshchenie"),
        ("первый подъезд справа напротив остановки", "pervyy podezd sprava naprotiv ostanovki")
    ]

    func testRussianSwipeAccuracyAndLatency() throws {
        let settings = FullKeyboardSettings(defaults: nil)
        let model = try XCTUnwrap(settings.swipeModel(for: .russian))
        var decoder = SwipeDecoder(model: model)
        let blocked = OffensiveWords.bundled("ru").blocked(allowSwearing: false)
        decoder.neverSuggest = TypingDecoder.NeverSuggest(blocked, model: model)
        let layouts: [(String, KeyboardLayout)] = [
            ("ru", KeyboardLayout(width: 402, language: .russian)),
            ("yasherty", KeyboardLayout(width: 402, language: .russianPhonetic)),
            ("yaverty", KeyboardLayout(width: 402, language: .russianPhonetic, letters: .yaverty)),
            ("translit", KeyboardLayout(width: 402, language: .russianTranslit))
        ]
        for (name, layout) in layouts {
            let keys = try XCTUnwrap(TypingDecoder.Keys(layout: layout))
            measureGestures(name, decoder: decoder, keys: keys, latin: layout.language == .russianTranslit)
        }
    }

    private func measureGestures(
        _ name: String, decoder: SwipeDecoder, keys: TypingDecoder.Keys, latin: Bool
    ) {
        var checksum = KeyboardBenchmarkChecksum()
        var timings: [Double] = []
        var top1 = 0
        var top3 = 0
        var misses: [String] = []
        for profile in 0..<4 {
            for (text, transliteration) in Self.messages {
                let words = text.split(separator: " ").map(String.init)
                let spelling = latin ? transliteration : text.replacingOccurrences(of: "ъ", with: "ь")
                let inputs = spelling.split(separator: " ").map(String.init)
                XCTAssertEqual(words.count, inputs.count)
                var previous: String?
                for (word, input) in zip(words, inputs) {
                    let path = gesture(input, keys: keys, profile: profile)
                    let start = CACurrentMediaTime()
                    let candidates = decoder.decode(
                        path.points, times: path.times, keys: keys, previous: previous, startsSentence: previous == nil
                    ).map(\.text)
                    timings.append((CACurrentMediaTime() - start) * 1_000)
                    previous = word
                    checksum.record(candidates)
                    if candidates.first == word {
                        top1 += 1
                    } else if profile == 0 {
                        misses.append("\(word)→\(candidates.first ?? "∅")")
                    }
                    if candidates.prefix(3).contains(word) { top3 += 1 }
                }
            }
        }
        timings.sort()
        let total = timings.count
        let median = String(format: "%.3f", timings[total / 2])
        let p95 = String(format: "%.3f", timings[total * 95 / 100])
        print("ZVUKEY-RU-SWIPE layout=\(name) total=\(total) top1=\(top1) top3=\(top3) "
              + "p50_ms=\(median) p95_ms=\(p95) checksum=\(checksum.value) misses=\(misses.joined(separator: ","))")
        XCTAssertEqual(total, 400)
        XCTAssertGreaterThanOrEqual(top1, 380, "\(name) first choice")
        XCTAssertGreaterThanOrEqual(top3, 392, "\(name) first three choices")
    }

    /// One straight path and three profiles with a consistent thumb offset,
    /// smooth drift and a short pause over repeated letters.
    private func gesture(
        _ input: String, keys: TypingDecoder.Keys, profile: Int
    ) -> (points: [CGPoint], times: [TimeInterval]) {
        let letters = Array(input)
        var pauses: Set<Int> = []
        var key = 0
        for index in letters.indices.dropFirst() {
            if letters[index - 1] == letters[index] {
                pauses.insert(key)
            } else {
                key += 1
            }
        }
        let path = SwipePath.timed(input, keys: keys, pausingOn: pauses, pause: 0.075)
        XCTAssertGreaterThan(path.points.count, 1, input)
        guard profile > 0 else { return path }
        let offset = [(0.0, 0.0), (0.12, 0.14), (-0.18, 0.16), (0.16, -0.14)][profile]
        let points = path.points.enumerated().map { index, point in
            let phase = Double(index) * 0.19 + Double(profile)
            return CGPoint(
                x: point.x + keys.pitch.width * (offset.0 + sin(phase) * 0.04),
                y: point.y + keys.pitch.height * (offset.1 + cos(phase) * 0.04)
            )
        }
        return (points, path.times)
    }
}
