import Foundation

/// High-precision local checks for devices without a suitable model. Leave ambiguous
/// constructions alone. For example, "make it work" isn't a subject and a verb.
nonisolated enum BasicGrammar {
    static func correct(_ text: String) -> String {
        var result = text
        for (pattern, replacement) in rules {
            result = result.replacingOccurrences(of: pattern, with: replacement, options: .regularExpression)
        }
        return result
    }

    private static let start = #"(?m)(?:^|(?<=[.!?] ))"#
    private static let rules: [(String, String)] = [
        // Keep paragraph breaks and deliberate indentation.
        (#"(?<=\p{L}) +([,!?])"#, "$1"),
        (#"(?<=\p{L}),(\p{L})"#, ", $1"),
        (#"(?<=\p{L}) {2,}(?=\p{L})"#, " "),

        // English agreement and common determiner errors.
        (#"\bi\b"#, "I"),
        (start + #"(I) (?:is|are)\b"#, "$1 am"),
        (start + #"(I|[Yy]ou|[Ww]e|[Tt]hey) has\b"#, "$1 have"),
        (start + #"([Yy]ou|[Ww]e|[Tt]hey) (?:is|am)\b"#, "$1 are"),
        (start + #"([Yy]ou|[Ww]e|[Tt]hey) was\b"#, "$1 were"),
        (start + #"([Hh]e|[Ss]he|[Ii]t) (?:are|am)\b"#, "$1 is"),
        (start + #"([Hh]e|[Ss]he|[Ii]t) have\b"#, "$1 has"),
        (start + #"([Hh]e|[Ss]he|[Ii]t) do(n['’]t)?\b"#, "$1 does$2"),
        (start + #"(I|[Yy]ou|[Ww]e|[Tt]hey) does(n['’]t)?\b"#, "$1 do$2"),
        (start + #"([Hh]e|[Ss]he|[Ii]t) go\b"#, "$1 goes"),
        (start + #"([Hh]e|[Ss]he|[Ii]t) (like|want|need|know|work|think|play|live|speak|love|run|look)\b"#, "$1 $2s"),
        (start + #"(I|[Ww]e|[Tt]hey|[Yy]ou) (like|want|need|know|work|think|play|live|speak|love|run|look)s\b"#,
         "$1 $2"),
        (#"\b([Dd]oes|[Dd]id|[Dd]oesn['’]t|[Dd]idn['’]t) (like|want|need|know|work|play|live|love|run)s\b"#, "$1 $2"),
        (#"\b([Dd]oesn['’]t|[Dd]idn['’]t) goes\b"#, "$1 go"),
        (#"\b([Aa]) (apple|egg|orange|idea|hour|umbrella|example|issue|update)\b"#, "$1n $2"),
        (#"\b([Aa])n (book|car|house|user|university|banana|test|message|day)\b"#, "$1 $2"),
        (#"\b([Tt]he|[Aa]n?) \1\b"#, "$1"),

        // Russian agreement, including common present-tense and past-tense forms.
        (start + #"([Яя]) (?:хочю|хочет|хочишь|хотю)\b"#, "$1 хочу"),
        (start + #"([Тт]ы) (?:хочишь|хотишь|хочет)\b"#, "$1 хочешь"),
        (start + #"([Мм]ы) (?:хочем|хочим|хочу)\b"#, "$1 хотим"),
        (start + #"([Вв]ы) (?:хочете|хочите)\b"#, "$1 хотите"),
        (start + #"([Оо]ни) (?:хочут|хочат|хочет)\b"#, "$1 хотят"),
        (start + #"([Оо]н[ао]?) (?:хотят|хочит|хочу)\b"#, "$1 хочет"),
        (start + #"([Мм]ы) (?:иду|идут|идёт|идет)\b"#, "$1 идём"),
        (start + #"([Оо]н[ао]?) (?:иду|идут)\b"#, "$1 идёт"),
        (start + #"([Оо]ни) (?:иду|идёт|идет)\b"#, "$1 идут"),
        (start + #"([Оо]н[ао]?) (работа|чита|гуля|дума|зна|дела)ют\b"#, "$1 $2ет"),
        (start + #"([Оо]ни) (работа|чита|гуля|дума|зна|дела)ет\b"#, "$1 $2ют"),
        (start + #"([Оо]на) (вчера )?(приш|уш|пош|ш)[её]л\b"#, "$1 $2$3ла"),
        (start + #"([Оо]н) (вчера )?(приш|уш|пош|ш)ла\b"#, "$1 $2$3ёл"),
        (start + #"([Оо]на) (вчера )?(был|ходил|сказал|сделал|видел|купил|гулял)\b"#, "$1 $2$3а"),
        (start + #"([Мм]ы|[Оо]ни|[Вв]ы) (вчера )?(был|ходил|сказал|сделал|видел|купил|гулял)а?\b"#, "$1 $2$3и"),
        (start + #"([Мм]не|[Тт]ебе|[Ее]му|[Ее]й|[Нн]ам|[Вв]ам|[Ии]м) нравиться\b"#, "$1 нравится"),
        (start + #"([Оо]н[ао]?) (учи|старае|собирае|занимае|находи)ться\b"#, "$1 $2тся"),
        (#"\b([Нн]ужно|[Нн]адо|[Мм]ожно|[Хх]очу|[Бб]уду) (учи|стара|занима|верну|встрети)тся\b"#, "$1 $2ться"),

        // Russian spelling, fixed phrases and punctuation.
        (#"\b([Нн])езна(ю|ешь|ет|ем|ете|ют)\b"#, "$1е зна$2"),
        (#"\b([Нн])е(могу|был[аи]?|буду|хочу|вижу|согласен)\b"#, "$1е $2"),
        (#"\b([Вв])рядли\b"#, "$1ряд ли"),
        (#"\b([Вв])о?общем\b"#, "$1 общем"),
        (start + #"([Пп])о приезду\b"#, "$1о приезде"),
        (#"\b([Вв]) течении (дня|недели|месяца|года|часа|минуты|секунды)\b"#, "$1 течение $2"),
        (#"\b([Пп])отомучто\b"#, "$1отому что"),
        (#"\b([Пп])ридти\b"#, "$1рийти"),
        (#"\b([Пп])рийд([её]шь|[её]м|[её]те?|ут|у)\b"#, "$1рид$2"),
        (#"\bСдесь\b"#, "Здесь"),
        (#"\bсдесь\b"#, "здесь"),
        (#"\b([Пп])ревет\b"#, "$1ривет"),
        (#"\b([Кк]ак) дила\b"#, "$1 дела"),
        (#"\b([Дд]умаю|[Зз]наю|[Сс]казал[иа]?|[Кк]ажется|[Уу]верен[аы]?) (что|чтобы|когда|почему|где|как)\b(?!-)"#,
         "$1, $2"),
        (#"\b([Хх]очу) чтобы\b"#, "$1, чтобы"),
        (#"\b([Пп]ривет|[Зз]дравствуй(?:те)?) (как дела|как ты|как вы)\b"#, "$1, $2"),
        (#"\b([Сс]кажи(?:те)?|[Пп]ришли(?:те)?|[Пп]окажи(?:те)?) пожалуйста (\p{L})"#, "$1, пожалуйста, $2")
    ]
}
