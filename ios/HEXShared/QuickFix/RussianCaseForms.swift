import Foundation

/// Only change a final phrase with a recognized governor and an explicit noun paradigm.
nonisolated enum RussianCaseForms {
    private enum Case: Int {
        case genitive, dative, instrumental, prepositional
    }

    private struct Noun {
        let gender: RussianAgreement.Form
        let forms: [String]

        init(_ gender: RussianAgreement.Form, _ gen: String, _ dat: String, _ ins: String, _ prep: String) {
            self.gender = gender
            forms = [gen, dat, ins, prep]
        }
    }

    private static let nouns = [
        "дочь": Noun(.feminine, "дочери", "дочери", "дочерью", "дочери"),
        "сестра": Noun(.feminine, "сестры", "сестре", "сестрой", "сестре"),
        "подруга": Noun(.feminine, "подруги", "подруге", "подругой", "подруге"),
        "семья": Noun(.feminine, "семьи", "семье", "семьёй", "семье"),
        "работа": Noun(.feminine, "работы", "работе", "работой", "работе"),
        "задача": Noun(.feminine, "задачи", "задаче", "задачей", "задаче"),
        "встреча": Noun(.feminine, "встречи", "встрече", "встречей", "встрече"),
        "неделя": Noun(.feminine, "недели", "неделе", "неделей", "неделе"),
        "крыша": Noun(.feminine, "крыши", "крыше", "крышей", "крыше"),
        "деревня": Noun(.feminine, "деревни", "деревне", "деревней", "деревне"),
        "брат": Noun(.masculine, "брата", "брату", "братом", "брате"),
        "отец": Noun(.masculine, "отца", "отцу", "отцом", "отце"),
        "друг": Noun(.masculine, "друга", "другу", "другом", "друге"),
        "сын": Noun(.masculine, "сына", "сыну", "сыном", "сыне"),
        "дом": Noun(.masculine, "дома", "дому", "домом", "доме"),
        "город": Noun(.masculine, "города", "городу", "городом", "городе"),
        "проект": Noun(.masculine, "проекта", "проекту", "проектом", "проекте"),
        "результат": Noun(.masculine, "результата", "результату", "результатом", "результате"),
        "договор": Noun(.masculine, "договора", "договору", "договором", "договоре"),
        "номер": Noun(.masculine, "номера", "номеру", "номером", "номере"),
        "ответ": Noun(.masculine, "ответа", "ответу", "ответом", "ответе"),
        "время": Noun(.neuter, "времени", "времени", "временем", "времени"),
        "письмо": Noun(.neuter, "письма", "письму", "письмом", "письме"),
        "сообщение": Noun(.neuter, "сообщения", "сообщению", "сообщением", "сообщении"),
        "решение": Noun(.neuter, "решения", "решению", "решением", "решении")
    ]

    private static let relatives: Set<String> = ["брат", "сестра", "отец", "сын", "дочь", "друг", "подруга", "семья"]
    private static let topics: Set<String> = [
        "говорю", "говорим", "говорили", "говорил", "говорила", "поговорим", "расскажи", "расскажите",
        "спросил", "спросила", "думаю", "думал", "думала", "думаем", "мечтаю", "мечтаем", "напомни", "помню"
    ]
    private static let transfers: Set<String> = [
        "дал", "дала", "дали", "отдал", "отдала", "отдали", "передал", "передала", "передали",
        "вернул", "вернула", "вернули", "послал", "послала", "послали", "отправил", "отправила", "отправили"
    ]
    private static let items: Set<String> = [
        "ключ", "ключи", "письмо", "сообщение", "посылку", "подарок", "книгу", "билет", "деньги", "документы"
    ]

    static func inflect(_ words: inout [String]) {
        guard let last = words.last, let noun = nouns[last] else { return }
        let end = words.count - 1
        for index in (max(0, end - 3) ..< end).reversed() {
            guard let required = governedCase(words, at: index, noun: last) else { continue }
            let mods = (index + 1) ..< end
            let forms = mods.compactMap { modifier(words[$0], gender: noun.gender, target: required) }
            guard forms.count == mods.count else { return }
            for (position, form) in zip(mods, forms) { words[position] = form }
            words[end] = noun.forms[required.rawValue]
            if required == .prepositional, let first = words[index + 1].first {
                words[index] = "аоиуыэ".contains(first) ? "об" : "о"
            }
            return
        }
    }

    private static func governedCase(_ words: [String], at index: Int, noun: String) -> Case? {
        let prefix = words[..<index]
        let previous = prefix.last ?? ""
        let modified = index < words.count - 2
        switch words[index] {
        case "без", "после", "до": return .genitive
        case "из" where modified || noun == "деревня": return .genitive
        case "нет" where prefix.isEmpty || ["меня", "тебя", "нас", "вас", "него", "неё", "нее", "них", "дома"]
            .contains(previous): return .genitive
        case "к", "рад", "рада", "рады": return .dative
        case "по" where noun == "семья" && prefix.contains("скучаю"): return .dative
        case "доволен", "довольна", "довольны", "горжусь", "гордимся": return .instrumental
        case "с" where relatives.contains(noun):
            let travel = ["пойду", "идём", "идем", "поедем", "поехали", "пришли", "гуляю", "вместе", "еду"]
            return prefix.contains(where: travel.contains) ? .instrumental : nil
        case "о", "об": return topics.contains(previous) ? .prepositional : nil
        default:
            guard modified, relatives.contains(noun) else { return nil }
            return isRecipient(words, after: index) ? .dative : nil
        }
    }

    private static func isRecipient(_ words: [String], after index: Int) -> Bool {
        if ["позвони", "позвоните", "напиши", "напишите"].contains(words[index]) { return true }
        // «Мне отдал ключ мой брат» has a postposed subject, not a recipient.
        guard index == 2, ["я", "ты", "он", "она", "мы", "вы", "они"].contains(words[0]) else { return false }
        return transfers.contains(words[1]) && items.contains(words[index])
    }

    private struct Modifier {
        let nominative: Set<String>
        let feminine: String
        let other: [String]
    }

    private static let modifiers: [Modifier] = {
        var result = ["нов", "стар", "важн", "свободн", "срочн", "интересн", "прошл", "перв"].map { stem in
            Modifier(nominative: [stem + "ый", stem + "ая", stem + "ое"], feminine: stem + "ой",
                     other: ["ого", "ому", "ым", "ом"].map { stem + $0 })
        }
        for stem in ["мо", "тво", "сво"] {
            result.append(Modifier(nominative: [stem + "й", stem + "я", stem + "ё", stem + "е"],
                                   feminine: stem + "ей", other: ["его", "ему", "им", "ём"].map { stem + $0 }))
        }
        for stem in ["наш", "ваш"] {
            result.append(Modifier(nominative: [stem, stem + "а", stem + "е"], feminine: stem + "ей",
                                   other: ["его", "ему", "им", "ем"].map { stem + $0 }))
        }
        return result + [
            Modifier(nominative: ["большой", "большая", "большое"], feminine: "большой",
                     other: ["большого", "большому", "большим", "большом"]),
            Modifier(nominative: ["следующий", "следующая", "следующее"], feminine: "следующей",
                     other: ["следующего", "следующему", "следующим", "следующем"])
        ]
    }()

    private static func modifier(_ word: String, gender: RussianAgreement.Form, target: Case) -> String? {
        for entry in modifiers {
            let result = gender == .feminine ? entry.feminine : entry.other[target.rawValue]
            if result == word || entry.nominative.contains(word) { return result }
        }
        return nil
    }
}

extension RussianCaseForms {
    /// The pack has a larger lexicon. Keep a narrow offline fallback for a single direct object.
    private static let transitive: Set<String> = [
        "вижу", "видим", "видит", "видел", "видела", "увидел", "увидела", "купил", "купила", "купили",
        "выбрал", "выбрала", "выбрали", "заказал", "заказала", "заказали", "нашёл", "нашел", "нашла", "нашли",
        "взял", "взяла", "взяли", "читаю", "читает", "читаем", "прочитал", "прочитала", "открыл", "открыла"
    ]

    private static let objectNouns = [
        "машина": "машину", "сумка": "сумку", "пицца": "пиццу", "кошка": "кошку", "собака": "собаку",
        "книга": "книгу", "ручка": "ручку", "газета": "газету", "записка": "записку", "дверь": "дверь"
    ]
    private static let objectAdjectives = [
        "новая": "новую", "старая": "старую", "красивая": "красивую", "белая": "белую", "большая": "большую",
        "интересная": "интересную", "синяя": "синюю", "моя": "мою", "твоя": "твою", "горячая": "горячую",
        "тяжёлая": "тяжёлую", "тяжелая": "тяжелую"
    ]

    static func directObject(_ sentence: RussianSentence) -> String? {
        let words = sentence.tokens
        guard words.count == 5, ["Я", "Ты", "Он", "Она", "Мы", "Они", "Вы"].contains(words[0]),
              transitive.contains(words[1]), let modifier = objectAdjectives[words[2]],
              let noun = objectNouns[words[3]] else { return nil }
        return sentence.replacing(2, with: modifier).replacing(3, with: noun).text
    }
}
