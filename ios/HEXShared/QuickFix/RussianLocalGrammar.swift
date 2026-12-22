import Foundation

/// Manual Quick Fix can change word forms. Dictation uses only the comma pass.
nonisolated enum RussianLocalGrammar {
    static func correct(_ text: String) -> String {
        guard QuickFixChecker.language(of: text) == "ru" else { return insertingCommas(in: text) }
        var result = text
        for (pattern, replacement) in agreement + spelling {
            result = result.replacingOccurrences(of: pattern, with: replacement, options: .regularExpression)
        }
        return insertingCommas(in: countedNouns(in: result))
    }

    static func insertingCommas(in text: String) -> String {
        var result = text
        for (pattern, replacement) in commas {
            result = result.replacingOccurrences(of: pattern, with: replacement, options: .regularExpression)
        }
        return result
    }

    private static let start = #"(?m)(?:^|(?<=[.!?] ))"#
    private static let pluralSubject = start +
        #"((?:[Дд]ети|[Рр]ебята|[Дд]евочки|[Мм]альчики|[Дд]рузья|[Рр]одители|[Шш]кольники|[Сс]туденты|[Оо]ни) "# +
        #"(?:(?:сейчас|часто|обычно|уже) )?)"#
    private static let activity = #"\b((?:[Ии]гра|[Гг]уля|[Оо]тдыха)(?:ю|ешь|ет|ем|ете|ют|л[аои]?)) в "#
    private static let agreement: [(String, String)] = [
        (pluralSubject + #"(игра|гуля|чита|работа|отдыха|дума|бега|рису)ет\b"#, "$1$2ют"),
        (pluralSubject + #"(ид|жд|жив)[её]т\b"#, "$1$2ут"),
        (pluralSubject + #"(сид|сп|говор|ход|смотр|люб|вид)ит\b"#, "$1$2ят"),
        // Keep destinations («идут гулять в парк»), games («играют в мяч»)
        // and longer names intact. Match a conjugated verb and a final place name.
        (activity + #"(парк|сквер)(?=[.!?]?\z)"#, "$1 в $2е"),
        (activity + #"(лес|сад)(?=[.!?]?\z)"#, "$1 в $2у"),
        (start + #"([Мм]ы) хочет\b"#, "$1 хотим"),
        (start + #"([Мм]ы) будет\b"#, "$1 будем"),
        (start + #"([Мм]ы|[Оо]ни|[Вв]ы) (вчера )?(приш|уш|пош|ш)[её]л\b"#, "$1 $2$3ли"),
        (start + #"((?:[Сс]ейчас |[Уу]тром )?[Мм]ы (?:часто |обычно )?)(говор|ход|люб|вид|смотр)ит\b"#, "$1$2им"),
        (start + #"((?:[Сс]ейчас |[Уу]тром )?[Мм]ы (?:часто |обычно )?)(работа|чита|дума|гуля)ет\b"#, "$1$2ем"),
        (start + #"([Вв]ы) (говор|ход|люб|вид|смотр)ишь\b"#, "$1 $2ите"),
        (start + #"([Оо]ни) (говор|ход|люб|вид|смотр)ит\b"#, "$1 $2ят"),
        (#"\b([Уу]мею|[Уу]меет|[Уу]меешь|[Уу]меем|[Уу]меют) говорит\b"#, "$1 говорить"),
        (#"\b([Уу]мею|[Бб]уду) (чита|игра|работа)ю\b"#, "$1 $2ть"),
        (#"\b([Уу]меет|[Бб]удет) (чита|игра|работа)ет\b"#, "$1 $2ть"),
        (#"\b([Уу]меем|[Бб]удем) (чита|игра|работа)ем\b"#, "$1 $2ть"),
        (#"\b([Нн]ужно|[Нн]адо|[Мм]ожно|[Хх]очу|[Мм]огу|[Мм]ожем|[Мм]ожешь|[Оо]н[ао]? может) "# +
         #"(подготови|встрети|верну|учи|договори|связа|присоедини|оста|выспа|постара)тся\b"#, "$1 $2ться"),

        // Restrict который to subjects with a known head and a compatible predicate.
        // Object and possessive clauses such as «книга, которую я читаю» keep their case.
        (#"\b([Кк]ниг[ау]|[Мм]ашин[ау]|[Сс]умк[ау]|[Зз]адач[ау]), (?:который|которое)\b"# +
         #"(?= (?:лежит|стоит|была|пришла|мне нравится)\b)"#, "$1, которая"),
        (#"\b([Фф]ильм|[Дд]ом|[Пп]роект|[Тт]елефон|[Аа]втобус), (?:которая|которое)\b"# +
         #"(?= (?:лежит|стоит|был|приш[её]л|мне нравится)\b)"#, "$1, который"),
        (#"\b([Пп]исьмо|[Сс]ообщение|[Оо]кно|[Зз]адание), (?:которая|который)\b"# +
         #"(?= (?:лежит|стоит|было|пришло|мне нравится)\b)"#, "$1, которое"),
        (#"\b([Сс]туденты|[Дд]ети|[Дд]рузья|[Лл]юди|[Кк]ниги|[Пп]исьма|[Сс]ообщения), который\b"# +
         #"(?= (?:лежат|стоят|были|пришли|сдали|мне нравятся)\b)"#, "$1, которые")
    ]

    private static let spelling: [(String, String)] = [
        (#"\b([Вв]) вторник\b"#, "$1о вторник"),
        (#"\b([Оо]) (этом|этой|этих|интересн(?:ом|ой|ых)|одном|одной)\b"#, "$1б $2"),
        (#"\b([Ии]з) за (?=[а-яё])"#, "$1-за "),
        (#"\b([Вв]с[её]) ?таки\b"#, "$1-таки"),
        // In «Кто то окно открыл?» то belongs to the noun. Only join before
        // familiar predicates where то cannot be the next word's determiner.
        (#"\b([Кк]то) то (?=(?:есть|был|будет|знает|видел|помнит|может|сможет|поможет|ждёт|ждет|"# +
         #"приш[её]л|уш[её]л|оставил|взял|сказал|писал|написал|звонил|звонит|приходит|стучит)\b)"#, "$1-то "),
        (#"\b([Кк]то|[Чч]то|[Гг]де|[Кк]огда|[Кк]ак|[Кк]уда|[Оо]ткуда|[Кк]ому|[Кк]ого|[Кк](?:ем|ом)|"# +
         #"[Чч](?:его|ему|[её]м|ей|ь(?:я|[её]|ю|и|его|ему|ей|им|их|ими|[её]м))|"# +
         #"[Кк]ак(?:ой|ая|ое|ие|ую|ого|ому|им|их|ими|ом)) нибудь\b"#, "$1-нибудь"),
        (#"\b([Кк]ак)будто\b"#, "$1 будто"),
        (#"\b([Пп]ожалуйст)о\b"#, "$1а"),
        // Preserve the case ending. Initial capitals could be surnames.
        (#"\bсабак(а|и|у|е|ой|ою|ам|ами|ах)?\b"#, "собак$1"),
        (#"\bкаров(а|ы|у|е|ой|ою|ам|ами|ах)?\b"#, "коров$1"),
        (#"\bмагозин(а|ы|у|е|ом|ов|ам|ами|ах)?\b"#, "магазин$1"),
        (#"\bздела(ть|л[аио]?|ю|ешь|ет|ем|ете|ют)\b"#, "сдела$1"),
        (#"\bЗдела(ть|л[аио]?|ю|ешь|ет|ем|ете|ют)\b"#, "Сдела$1"),
        (#"\b([Жж])ыв([её]т|ут|[её]м|[её]те|[её]шь|у)\b"#, "$1ив$2")
    ]

    private static let commas: [(String, String)] = [
        (#"\b([Дд]умаю|[Зз]наю|[Зз]наешь|[Сс]казал[иа]?|[Кк]ажется|[Уу]верен[аы]?|[Нн]адеюсь|[Пп]омнишь) "# +
         #"(что|чтобы|когда|почему|где|как|куда)(?= \p{L})"# +
         #"(?! (?:то|нибудь|либо|и|свои пять пальцев|дважды два)\b)"#, "$1, $2"),
        (#"\b([Хх]очу) чтобы\b"#, "$1, чтобы"),
        (#"\b([Пп]ривет|[Зз]дравствуй(?:те)?) (как дела|как ты|как вы|как у тебя|как у вас)\b"#, "$1, $2"),
        (#"\b((?:[Сс]кажи|[Пп]одскажи|[Пп]ришли|[Пп]окажи|[Пп]роверь|[Пп]ередай)(?:те)?(?: мне)?) "# +
         #"пожалуйста (?=\p{L})"#, "$1, пожалуйста, "),
        (start + #"([Пп]ожалуйста) (?=(?:скажи|проверь|ответь|перезвони|подскажи|пришли|напиши)(?:те)?\b)"#,
         "$1, "),
        (#"\b((?:[Пп]роверь|[Пп]ерезвони|[Пп]ришли|[Оо]тветь)(?:те)?) пожалуйста(?=[.!?]?$)"#,
         "$1, пожалуйста"),
        (#"\b((?:[Пп]озвони|[Нн]апиши)(?:те)?(?: мне)?) когда (?!(?:то|нибудь|либо)\b)(?=\p{L})"#,
         "$1, когда "),
        (#"\b([Пп]озвоню|[Нн]апишу|[Сс]кажу|[Оо]твечу) как только (?=\p{L})"#, "$1, как только "),
        (#"\b([Сс]пасибо) что (?=[а-яё])"#, "$1, что "),
        (start + #"([Дд]умаю|[Мм]не кажется) (я|ты|он[аои]?|мы|вы)\b"#, "$1, $2"),
        // «одно но» and «буква а» name words or letters, not conjunctions.
        (#"(?<=[а-яё])(?<!\b[Оо]дно)(?<!\b[Бб]ольшое)(?<!\b[Сс]оюз)(?<!\b[Сс]лово) но (?=[а-яё])"#, ", но "),
        (#"(?<=[а-яё])(?<!\b[Бб]уква)(?<!\b[Сс]оюз)(?<!\b[Сс]лово) а (?=(?:я|ты|он[аои]?|мы|вы|уже|потом|затем)\b)"#,
         ", а ")
    ]
}

private extension RussianLocalGrammar {
    struct Noun {
        let two: String
        let few: String
        let many: String
    }

    // Only explicit count forms. Guessing endings would change words like «треть»
    // in fractions and names which happen to look like common nouns.
    static let nouns: [String: Noun] = {
        var result: [String: Noun] = [:]
        func add(_ two: String, _ singular: String, _ few: String, _ many: String) {
            for word in [singular, few, many] {
                result[word] = Noun(two: two, few: few, many: many)
            }
        }
        add("два", "билет", "билета", "билетов")
        add("два", "стул", "стула", "стульев")
        add("два", "телефон", "телефона", "телефонов")
        add("два", "вопрос", "вопроса", "вопросов")
        add("два", "брат", "брата", "братьев")
        add("два", "кот", "кота", "котов")
        add("два", "час", "часа", "часов")
        add("два", "день", "дня", "дней")
        add("два", "месяц", "месяца", "месяцев")
        add("два", "год", "года", "лет")
        add("два", "рубль", "рубля", "рублей")
        add("два", "файл", "файла", "файлов")
        add("две", "строка", "строки", "строк")
        add("два", "окно", "окна", "окон")
        add("два", "письмо", "письма", "писем")
        add("два", "сообщение", "сообщения", "сообщений")
        add("два", "задание", "задания", "заданий")
        add("две", "книга", "книги", "книг")
        add("две", "задача", "задачи", "задач")
        add("две", "чашка", "чашки", "чашек")
        add("две", "неделя", "недели", "недель")
        add("две", "минута", "минуты", "минут")
        add("две", "секунда", "секунды", "секунд")
        return result
    }()

    static func countedNouns(in text: String) -> String {
        var parts = text.components(separatedBy: " ")
        for index in parts.indices.dropFirst() {
            let count = parts[index - 1]
            let numeral = count.lowercased()
            guard count == numeral || count == numeral.capitalized else { continue }
            let word = parts[index].prefix(while: \.isLetter)
            guard let entry = nouns[String(word)] else { continue }
            let suffix = parts[index].dropFirst(word.count)
            guard suffix.allSatisfy({ ".,!?…".contains($0) }) else { continue }
            let form: String
            switch numeral {
            case "два", "две":
                parts[index - 1] = count == numeral ? entry.two : entry.two.capitalized
                form = entry.few
            case "три", "четыре":
                form = entry.few
            case "пять", "шесть", "семь", "восемь", "девять", "десять":
                form = entry.many
            default:
                continue
            }
            parts[index] = form + suffix
        }
        return parts.joined(separator: " ")
    }
}
