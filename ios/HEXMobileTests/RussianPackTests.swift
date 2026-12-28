import Foundation
import Testing
@testable import HEX

struct RussianPackTests {
    private static let local = ProcessInfo.processInfo.environment["ZVUKEY_RUSSIAN_PACK"]
    private static let download = ProcessInfo.processInfo.environment["ZVUKEY_TEST_RUSSIAN_DOWNLOAD"] == "1"
    private let directory = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)

    @Test @MainActor func runtimeNoticesAreLocalAndWeightsAreOptional() throws {
        let url = try #require(Bundle.main.url(forResource: "ONNXRuntimeNotices", withExtension: "txt"))
        let notice = try String(contentsOf: url, encoding: .utf8)
        #expect(notice.contains("Copyright (c) Microsoft Corporation"))
        #expect(AcknowledgementsView.shown.contains { $0.body.contains("OpenCorpora 0.92") })
        let plugins = try #require(Bundle.main.builtInPlugInsURL)
        let keyboard = plugins.appending(path: "HEXKeyboard.appex")
        let resources = try #require(Bundle(url: keyboard))
        for bundle in [Bundle.main, resources] {
            #expect(bundle.url(forResource: "model", withExtension: "ort") == nil)
            #expect(bundle.url(forResource: "ZvuKey-Russian-v1", withExtension: "zip") == nil)
        }
    }

    @Test func digestChecksSizeAndContentsAndRefusesLinks() throws {
        let manager = FileManager.default
        try manager.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? manager.removeItem(at: directory) }
        let file = directory.appending(path: "fixture")
        let pin = ModelFilePin(
            bytes: 3, sha256: "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad"
        )
        #expect(try !pin.matches(file))
        try Data("abc".utf8).write(to: file)
        #expect(try pin.matches(file))
        let alias = directory.appending(path: "alias")
        try manager.createSymbolicLink(at: alias, withDestinationURL: file)
        #expect(try !pin.matches(alias))
        try Data("abd".utf8).write(to: file)
        #expect(try !pin.matches(file))
        try Data("abcd".utf8).write(to: file)
        #expect(try !pin.matches(file))
    }

    @Test func lookupRejectsCorruptIndexEntries() throws {
        let file = directory
        defer { try? FileManager.default.removeItem(at: file) }
        try Data([1, 2, 3]).write(to: file)
        #expect(throws: RussianGrammarPack.Failure.integrity) { try RussianTable(file: file) }
        var data = Data([2, 0, 0, 0, 0, 0, 0, 0, 3, 0, 0, 0, 6, 0, 0, 0])
        data.append(contentsOf: "a\0xb\0y".utf8)
        try data.write(to: file)
        let table = try RussianTable(file: file)
        #expect(table["a"] == "x")
        #expect(table["b"] == "y")
        #expect(table["c"] == nil)
        data[8] = 200
        try data.write(to: file, options: .atomic)
        let broken = try RussianTable(file: file)
        #expect(broken["a"] == nil)
        #expect(broken["b"] == nil)
    }

    @Test func incompleteOrInvalidPackIsNotInstalled() throws {
        let pack = RussianGrammarPack(directory: directory)
        let installer = RussianGrammarInstaller(pack: pack)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        try UUID().uuidString.write(to: pack.receipt, atomically: true, encoding: .utf8)
        #expect(pack.installedID == nil)
        #expect(throws: RussianGrammarPack.Failure.integrity) { try installer.install(pack.receipt) }
        #expect(pack.installedID == nil)
        #expect(throws: RussianGrammarPack.Failure.integrity) { try pack.verify("../unlisted") }
        try installer.remove()
        try installer.remove()
        #expect(!FileManager.default.fileExists(atPath: directory.path))
    }

    @Test func downloadRejectsInsecureTransport() async {
        await #expect(throws: URLError.self) {
            try await ModelDownload.fetch(
                source: URL(string: "http://example.invalid/")!, size: 1, cellular: false,
                progress: { _ in Issue.record("Unexpected progress") },
                install: { _ in Issue.record("Unexpected file") }
            )
        }
    }

    @Test(.enabled(if: local != nil)) func verifiedArchiveAndReplacement() throws {
        let pack = RussianGrammarPack(directory: directory)
        let installer = RussianGrammarInstaller(pack: pack)
        let archive = URL(fileURLWithPath: try #require(Self.local))
        defer { try? installer.remove() }
        try installer.install(archive)
        let first = try #require(pack.installedID)
        #expect(try directory.resourceValues(forKeys: [.isExcludedFromBackupKey]).isExcludedFromBackup == true)
        let pieces = try RussianTable(file: pack.verify("pieces.dat"))
        #expect(pieces["[CLS]"] == "101")
        let forms = try RussianTable(file: pack.verify("morphology.dat"))
        #expect(forms["играют"]?.contains("pres-indc:играть") == true)
        #expect(throws: RussianGrammarPack.Failure.integrity) { try installer.install(pack.receipt) }
        #expect(pack.installedID == first)
        try installer.install(archive)
        let second = try #require(pack.installedID)
        #expect(first != second)
        try installer.remove()
        #expect(pack.installedID == nil)
        #expect(!FileManager.default.fileExists(atPath: directory.path))
    }

    @Test func cancelledRequestDoesNotStartATransfer() async {
        let pack = RussianGrammarPack(directory: directory)
        let installer = RussianGrammarInstaller(pack: pack)
        let request = Task {
            withUnsafeCurrentTask { $0?.cancel() }
            try await installer.download(cellular: false) { _ in Issue.record("Unexpected download progress") }
        }
        await #expect(throws: CancellationError.self) { try await request.value }
        #expect(!FileManager.default.fileExists(atPath: directory.path))
    }

    @Test(.enabled(if: download)) func actualPublishedDownload() async throws {
        let pack = RussianGrammarPack(directory: directory)
        let installer = RussianGrammarInstaller(pack: pack)
        defer { try? installer.remove() }
        try await installer.download(cellular: true, progress: { _ in })
        #expect(pack.installedID != nil)
        let checker = QuickFixChecker(russian: RussianGrammar(pack: pack)) { _, _ in nil }
        let result = await checker.check("мама купил хлеб")
        #expect(result.source == .russianGrammar)
        #expect(result.correction == "мама купила хлеб")
        try installer.remove()
        #expect(await checker.check("мама купил хлеб").note == .noPack)
        #expect(await checker.check("Дети играет в парке.").correction == "Дети играют в парке.")
        #expect(await checker.check("малако").correction == "молоко")
    }
}

extension RussianPackTests {
    @Test(.enabled(if: local != nil)) func sentenceChecksUseTheRealPack() async throws {
        let pack = RussianGrammarPack(directory: directory)
        let installer = RussianGrammarInstaller(pack: pack)
        defer { try? installer.remove() }
        try installer.install(URL(fileURLWithPath: try #require(Self.local)))
        let checker = QuickFixChecker(russian: RussianGrammar(pack: pack)) { _, _ in nil }
        for (input, expected, source) in [
            ("Дети играет в парке.", "Дети играют в парке.", QuickFixChecker.Source.basic),
            ("Мама купил хлеб.", "Мама купила хлеб.", .russianGrammar),
            ("Мама купил хлеб", "Мама купила хлеб", .russianGrammar),
            ("мама купил хлеб", "мама купила хлеб", .russianGrammar),
            ("мама купил хлеб.", "мама купила хлеб.", .russianGrammar),
            ("он вернулся из школа", "он вернулся из школы", .russianGrammar),
            ("я купил красивая машина", "я купил красивую машину", .russianForms),
            ("я купил красивая машина?", "я купил красивую машину?", .russianForms),
            ("я куплю малако", "я куплю молоко", .russianSpelling),
            ("Дети играет в парк", "Дети играют в парке", .basic),
            ("письмо была отправлена вчера", "письмо было отправлено вчера", .basic),
            ("Мы говорили о новый проект.", "Мы говорили о новом проекте.", .basic),
            ("Мы передали документы наш друг.", "Мы передали документы нашему другу.", .basic),
            ("Вчера кошка убежал домой!", "Вчера кошка убежала домой!", .basic),
            ("Отчёт была готова.", "Отчёт был готов.", .basic),
            ("Я купил красивая машина.", "Я купил красивую машину.", .russianForms),
            ("Она прочитала интересная книга.", "Она прочитала интересную книгу.", .russianForms),
            ("Он вернулся из школа.", "Он вернулся из школы.", .russianGrammar),
            ("Я куплю малако.", "Я куплю молоко.", .russianSpelling),
            ("Она пришел домой.", "Она пришла домой.", .basic)
        ] {
            let result = await checker.check(input)
            #expect(result.correction == expected)
            #expect(result.source == source)
            #expect(result.note == nil)
            let second = await checker.check(expected)
            #expect(second.correction == nil)
        }
        for protected in [
            "мы идём в парк", "дети играют в парке", "дети играют в футбол", "она уже дома",
            "мы идём гулять в парк", "я в пути", "сегодня я дома!", "Привет, я в парке",
            "Я вчера ходить в магазин.", "Это мой новый дом.", "Анна не придёт сегодня.",
            "Доктор сказала правду.", "Не хочу.", "Дети играют в Zoom.", "Было −15 градусов.",
            "Письмо отправила сестра.", "Его письма не было.", "Дверь было видно издалека.",
            "Брат вернулся поздно.", "Она любит свою работу.", "Я горжусь своей дочерью.",
            "Вчера было холодно.", "Сегодня мама дома.", "Мы поехали с другом.",
            "Она уже вернулась домой.", "Мы передали документы нашему другу.",
            "Она живёт в Москве.", "Мы встретимся в 10:30.", "Они уже дома! 😊"
        ] {
            let result = await checker.check(protected)
            #expect(result.correction == nil)
        }
    }

    @Test(.enabled(if: local != nil)) func restrictedMemoryAndDamageLeaveFallbacksWorking() async throws {
        let pack = RussianGrammarPack(directory: directory)
        let installer = RussianGrammarInstaller(pack: pack)
        defer { try? installer.remove() }
        try installer.install(URL(fileURLWithPath: try #require(Self.local)))
        let low = QuickFixChecker(russian: RussianGrammar(pack: pack, available: { 0 })) { _, _ in nil }
        let skipped = await low.check("Мама купил хлеб.")
        #expect(skipped.correction == nil)
        #expect(skipped.note == .limited)
        #expect(await low.check("мама купил хлеб").note == .limited)
        #expect(await low.check("Дети играет в парк").correction == "Дети играют в парке")
        #expect(await low.check("письмо была отправлена").correction == "письмо было отправлено")
        #expect(await low.check("Я взял синяя ручка.").correction == "Я взял синюю ручку.")
        #expect(await low.check("малако").correction == "молоко")
        #expect(await low.check("Она пришел домой.").correction == "Она пришла домой.")
        #expect(throws: RussianGrammarPack.Failure.memory) {
            _ = try RussianTagger(pack: pack, available: { RussianGrammar.loadBudget - 1 })
        }
        let stream = try FileHandle(forWritingTo: pack.model)
        try stream.write(contentsOf: Data("damaged".utf8))
        try stream.close()
        let checker = QuickFixChecker(russian: RussianGrammar(pack: pack)) { _, _ in nil }
        let corrupt = await checker.check("Мама купил хлеб.")
        #expect(corrupt.correction == nil)
        #expect(corrupt.note == .repair)
        try installer.remove()
        let absent = await checker.check("Мама купил хлеб.")
        #expect(absent.note == .noPack)
        #expect(absent.correction == nil)
    }

    @Test(.enabled(if: local != nil)) func inflectionsMustPreserveMeaning() throws {
        let pack = RussianGrammarPack(directory: directory)
        let installer = RussianGrammarInstaller(pack: pack)
        defer { try? installer.remove() }
        try installer.install(URL(fileURLWithPath: try #require(Self.local)))
        let policy = try RussianGrammarPolicy(forms: RussianTable(file: pack.verify("morphology.dat")))
        for (before, after, accepted) in [
            ("Сестра написал письмо.", "Сестра написала письмо.", true),
            ("Дети играет в парке.", "Дети играют в парке.", true),
            ("Он вернулся из школа.", "Он вернулся из школы.", true),
            ("Мама купил хлеб.", "Папа купил хлеб.", false),
            ("Она не пришла.", "Она пришла.", false),
            ("Он видит кошку.", "Он видит собаку.", false),
            ("Она ушла.", "Она уходит.", false),
            ("Хочу прочитал книгу.", "Хочу прочитать книгу.", true),
            ("Хочу прочитал книгу.", "Хочу читать книгу.", false),
            ("Мы будем учится вместе.", "Мы будем учиться вместе.", true),
            ("Ты ходил домой.", "Ты ходила домой.", false),
            ("Я читаю книги.", "Я читаю книгу.", false),
            ("Она гуляла.", "Она гуляла?", false)
        ] {
            let original = try #require(RussianSentence(before))
            let candidate = try #require(RussianSentence(after))
            #expect(policy.accepts(candidate, for: original) == accepted, "\(before) → \(after)")
        }
    }

    @Test func draftFormattingIsPrivateToThePack() throws {
        for (message, canonical) in [
            ("мама купил хлеб", "Мама купил хлеб."),
            ("Мама купил хлеб", "Мама купил хлеб."),
            ("мама купил хлеб!", "Мама купил хлеб!"),
            ("ёжик уже дома?", "Ёжик уже дома?"),
            ("Знаю, когда ты будешь!", "Знаю, когда ты будешь!")
        ] {
            let input = try #require(RussianMessage(message))
            #expect(input.sentence.text == canonical)
            #expect(input.restoringStyle(in: canonical) == message)
        }
    }

    @Test func onlyOnePlainSentenceReachesTheTagger() {
        #expect(RussianSentence("Дети играет в парке.")?.text == "Дети играет в парке.")
        #expect(RussianSentence("Знаю, когда ты будешь!")?.text == "Знаю, когда ты будешь!")
        // The tagger contract still requires both. Only its input adapter may supply them.
        #expect(RussianSentence("Дети играет в парке") == nil)
        #expect(RussianSentence("без заглавной буквы.") == nil)
        for text in [
            "Дети", "Рядом  два пробела.", "мама купил хлеб,", "это черновик…", "это я!!",
            "дети играют в Zoom", "проверь 20 слов", "было так\nстало иначе", "она уже в Москве",
            "Имя Иван.", "На улице −10.", "Здесь код.\nВот он.", "Слово. Второе слово.",
            "У неё iPhone.", "Это я 👋!", "Это ооочень важно!", "Домик на example.org."
        ] {
            #expect(RussianSentence(text) == nil)
            #expect(RussianMessage(text) == nil)
        }
    }
}

extension RussianPackTests {
    @Test(.enabled(if: local != nil)) func timedRequestsUsePackFormsBeforeLoadingTheTagger() async throws {
        let pack = RussianGrammarPack(directory: directory)
        let installer = RussianGrammarInstaller(pack: pack)
        defer { try? installer.remove() }
        try installer.install(URL(fileURLWithPath: try #require(Self.local)))
        let checker = QuickFixChecker(russian: RussianGrammar(pack: pack, available: { 0 })) { _, _ in nil }
        let normal = QuickFixChecker(russian: RussianGrammar(pack: pack)) { _, _ in nil }
        for (draft, corrected) in [
            ("я уже проверил новая версия", "я уже проверил новую версию"),
            ("Ты вчера прочитала интересная книга?", "Ты вчера прочитала интересную книгу?"),
            ("Я купил новая ручка сегодня.", "Я купил новую ручку сегодня."),
            ("мы недавно заказали новая сумка", "мы недавно заказали новую сумку"),
            ("Я завтра куплю новая ручка.", "Я завтра куплю новую ручку."),
            ("Я сегодня открыл новая задача.", "Я сегодня открыл новую задачу."),
            ("мы только что загрузили новая программа", "мы только что загрузили новую программу")
        ] {
            let result = await checker.check(draft)
            #expect(result.source == .russianForms)
            #expect(result.correction == corrected)
            #expect(await checker.check(corrected).correction == nil)
            #expect(await normal.check(draft).correction == corrected)
            #expect(await normal.check(corrected).correction == nil, "\(corrected)")
        }
        for text in [
            "Если успеешь закончить, напиши", "Врач сказал, что мы вернулись домой.",
            "Я хочу узнать, как можно обновить Xcode", "Мои друзья уже приехали",
            "Скажи, пожалуйста, есть ли билеты", "Я вижу, что дети пишут письмо",
            "Кто-то пишет в Slack.", "У меня два отчёта", "До конца недели",
            "Мы уже закончили работу.", "Родители сегодня вернулись домой."
        ] {
            #expect(await normal.check(text).correction == nil, "\(text)")
        }
        for text in [
            "Я вчера спал целая неделя.", "Я уже проверил новую версию.",
            "Я думаю, новая версия готова.", "Я уже проверил чужие задачи.",
            "Я уже пришёл новая книга.", "Ты вчера купил книги?",
            "Я открыл новая версия сайта.", "Я только что загрузил GitHub.",
            "Я не проверил новая версия.", "Она уже здесь, новая версия."
        ] {
            #expect(await checker.check(text).correction == nil, "\(text)")
        }
    }
}
