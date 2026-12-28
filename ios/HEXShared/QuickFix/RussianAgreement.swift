import Foundation

/// Manual checks only. Work with the same short, plain sentence the optional pack accepts.
nonisolated enum RussianAgreement {
    enum Form: Int {
        case masculine, feminine, neuter, plural
    }

    struct Forms {
        let words: [String]

        init(_ masculine: String, _ feminine: String, _ neuter: String, _ plural: String) {
            words = [masculine, feminine, neuter, plural]
        }

        subscript(_ form: Form) -> String { words[form.rawValue] }

        static func index(_ groups: [Forms]) -> [String: Forms] {
            var result = [String: Forms]()
            for group in groups {
                for word in group.words {
                    result[word] = group
                    result[word.replacingOccurrences(of: "ё", with: "е")] = group
                }
            }
            return result
        }
    }

    private static let subjects: [String: Form] = {
        var result = [String: Form]()
        let groups: [(Form, String)] = [
            (.masculine, "он брат папа сын дедушка мальчик друг кот пёс пес ребёнок ребенок"),
            (.masculine, "фильм ветер дом телефон отчёт отчет проект документ файл ответ поезд автобус урок договор"),
            (.feminine, "она сестра мама дочь тётя тетя бабушка девочка подруга кошка собака команда семья"),
            (.feminine, "книга работа машина дверь помощь задача заявка встреча комната куртка идея история программа"),
            (.neuter, "оно окно платье солнце здание письмо сообщение задание приложение решение место"),
            (.plural, "они мы вы дети родители друзья ребята девочки мальчики"),
            (.plural, "окна письма сообщения задания приложения документы файлы отчёты отчеты туфли")
        ]
        for (form, names) in groups {
            for name in names.split(separator: " ") { result[String(name)] = form }
        }
        return result
    }()

    private static let adjectives: [String: Forms] = {
        let hard = [
            "нов", "стар", "огромн", "сильн", "свободн", "интересн", "красив", "удобн", "холодн",
            "бел", "важн", "нужн", "сложн", "срочн", "стиральн", "тёпл", "перв"
        ]
        let regular = hard.map {
            Forms($0 + "ый", $0 + "ая", $0 + "ое", $0 + "ые")
        }
        return Forms.index(regular + [
            Forms("мой", "моя", "моё", "мои"), Forms("твой", "твоя", "твоё", "твои"),
            Forms("наш", "наша", "наше", "наши"), Forms("ваш", "ваша", "ваше", "ваши"),
            Forms("большой", "большая", "большое", "большие"),
            Forms("маленький", "маленькая", "маленькое", "маленькие"),
            Forms("последний", "последняя", "последнее", "последние"),
            Forms("хороший", "хорошая", "хорошее", "хорошие")
        ])
    }()

    private static let times: Set<String> = [
        "сегодня", "завтра", "вчера", "утром", "вечером", "уже", "только", "недавно", "сейчас", "наконец",
        "часто", "обычно", "очень", "почти", "ещё", "еще", "не"
    ]

    static func correct(_ text: String) -> String {
        guard let message = RussianMessage(text), !message.sentence.tokens.contains(",") else { return text }
        let original = message.sentence.tokens.dropLast().map { $0.lowercased() }
        var words = original
        agree(&words)
        RussianCaseForms.inflect(&words)
        guard words != original else { return text }
        if text.first?.isUppercase == true { words[0] = words[0].capitalized }
        return words.joined(separator: " ") + (text.last?.isPunctuation == true ? String(text.suffix(1)) : "")
    }

    private static func agree(_ words: inout [String]) {
        var start = 0
        if times.contains(words[0]) { start += 1 }
        if let position = presentation(in: words, from: start) {
            agreePresentation(&words, from: position)
            return
        }
        if agreePresent(&words, from: start) { return }
        guard let head = noun(in: words, from: start), let form = subjects[words[head]],
              let index = predicate(in: words, after: head) else { return }
        // «Его письма не было» has no plural subject. Require an explicit plural marker.
        if form == .plural, !people.contains(words[head]),
           !words[start ..< head].contains(where: { $0 == "все" || adjectives[$0]?[.plural] == $0 }) { return }
        if words[index] == "было", ["видно", "слышно", "можно", "нельзя", "надо", "нужно"]
            .contains(words.dropFirst(index + 1).first ?? "") { return }
        if predicates[words[index]] != nil { agreeModifiers(&words, range: start ..< head, form: form) }
        agreePredicate(&words, head: head, index: index, form: form)
    }

    private static func agreePresent(_ words: inout [String], from start: Int) -> Bool {
        guard let person = persons[words[start]], let index = predicate(in: words, after: start),
              let verb = present[words[index]], !["любим", "видим"].contains(words[index]) else { return false }
        words[index] = verb[person]
        return true
    }

    private static func agreePredicate(_ words: inout [String], head: Int, index: Int, form: Form) {
        let verb = words[index]
        if let group = predicates[verb] {
            replace(&words[index], using: group, form: form)
            if index + 1 < words.count, group[.masculine] == "был", let complement = participles[words[index + 1]] {
                replace(&words[index + 1], using: complement, form: form)
            }
        } else if let group = participles[verb] {
            replace(&words[index], using: group, form: form)
        } else if let group = writing[verb], people.contains(words[head]) {
            replace(&words[index], using: group, form: form)
        } else if ["ходить", "работать", "гулять", "играть"].contains(verb) {
            guard ["он", "она", "они", "мы"].contains(words[head]), words[..<index].contains("вчера") else { return }
            words[index] = past(String(verb.dropLast(2)) + "л")[form]
        }
    }

    private static func predicate(in words: [String], after head: Int) -> Int? {
        var index = head + 1
        if words[index...].starts(with: ["каждый", "день"]) { index += 2 }
        for _ in 0 ..< 2 where index < words.count && times.contains(words[index]) { index += 1 }
        return index < words.count ? index : nil
    }

    private static func noun(in words: [String], from first: Int) -> Int? {
        var index = first
        while index < words.count, index < first + 2 {
            guard adjectives[words[index]] != nil || ["все", "его", "её", "ее", "их"].contains(words[index])
            else { break }
            index += 1
        }
        guard index < words.count, subjects[words[index]] != nil else { return nil }
        return index
    }

    private static func agreeModifiers(_ words: inout [String], range: Range<Int>, form: Form) {
        for index in range {
            if let adjective = adjectives[words[index]] { replace(&words[index], using: adjective, form: form) }
        }
    }

    private static func replace(_ word: inout String, using variants: Forms, form: Form) {
        let corrected = variants[form]
        if word != corrected.replacingOccurrences(of: "ё", with: "е") { word = corrected }
    }

    private static func presentation(in words: [String], from start: Int) -> Int? {
        let word = words[start]
        if ["это", "вот", "здесь", "там"].contains(word) { return start + 1 }
        if ["стоял", "лежал", "сломался", "закончился"].contains(predicates[word]?[.masculine] ?? "") {
            return start
        }
        guard start + 1 < words.count else { return nil }
        let next = words[start + 1]
        if word == "у", ["меня", "тебя", "него", "неё", "нее", "нас", "вас", "них"].contains(next) {
            return start + (words.dropFirst(start + 2).first == "есть" ? 3 : 2)
        }
        if (word == "на" && next == "улице") || (word == "перед" && next == "нами") { return start + 2 }
        if ["мне", "тебе", "ему", "ей", "нам", "вам", "им"].contains(word),
           ["нужна", "нужен", "нужно", "нужны", "нравится", "нравятся"].contains(next) { return start + 2 }
        return nil
    }

    private static func agreePresentation(_ words: inout [String], from start: Int) {
        guard start < words.count else { return }
        let verb = predicates[words[start]]
        let first = verb == nil ? start : start + 1
        guard let head = noun(in: words, from: first), head == words.count - 1,
              let form = subjects[words[head]], !persons.keys.contains(words[head]) else { return }
        agreeModifiers(&words, range: first ..< head, form: form)
        if let verb { replace(&words[start], using: verb, form: form) }
    }
}

private extension RussianAgreement {
    static let people: Set<String> = [
        "он", "она", "они", "мы", "вы", "сестра", "мама", "бабушка", "папа", "тётя", "тетя",
        "брат", "сын", "дедушка", "мальчик", "друг", "ребёнок", "ребенок",
        "девочка", "дочь", "подруга", "дети", "родители", "друзья", "ребята", "девочки", "мальчики"
    ]

    static func past(_ stem: String) -> Forms {
        Forms(stem, stem + "а", stem + "о", stem + "и")
    }

    static let writing = Forms.index(["писал", "написал", "ответил", "позвонил", "сказал"].map(past))

    static let predicates: [String: Forms] = {
        let plain = [
            "был", "победил", "спал", "уснул", "устал", "стоял", "лежал", "сидел", "работал", "гулял",
            "прибыл", "уехал", "приехал", "опоздал", "убежал", "играл", "пообедал", "заболел"
        ]
        let reflexive = [
            "вернул", "оказал", "закончил", "начал", "сломал", "открыл", "закрыл", "остал", "проснул"
        ].map { Forms($0 + "ся", $0 + "ась", $0 + "ось", $0 + "ись") }
        let motion = ["ш", "уш", "приш", "пош", "взош", "заш", "выш"].map {
            Forms($0 + "ёл", $0 + "ла", $0 + "ло", $0 + "ли")
        }
        return Forms.index(plain.map(past) + reflexive + motion)
    }()

    static let participles = Forms.index(
        ["готов", "открыт", "закрыт", "отправлен", "выполнен", "подписан", "одобрен", "получен", "сделан"].map {
            Forms($0, $0 + "а", $0 + "о", $0 + "ы")
        }
    )

    static let persons = ["я": 0, "ты": 1, "он": 2, "она": 2, "оно": 2, "мы": 3, "вы": 4, "они": 5]

    static let present: [String: [String]] = {
        let stems = ["работа", "чита", "дума", "гуля", "дела", "зна", "игра", "понима", "отвеча", "помога"]
        let verbs = stems.map { stem in ["ю", "ешь", "ет", "ем", "ете", "ют"].map { stem + $0 } } + [
            ["смотрю", "смотришь", "смотрит", "смотрим", "смотрите", "смотрят"],
            ["говорю", "говоришь", "говорит", "говорим", "говорите", "говорят"],
            ["вижу", "видишь", "видит", "видим", "видите", "видят"],
            ["люблю", "любишь", "любит", "любим", "любите", "любят"],
            ["пишу", "пишешь", "пишет", "пишем", "пишете", "пишут"]
        ]
        return Dictionary(uniqueKeysWithValues: verbs.flatMap { forms in forms.map { ($0, forms) } })
    }()
}
