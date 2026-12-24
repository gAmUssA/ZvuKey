/// Exact sound-alikes for common words and short phrases. A close spelling can
/// be a different Russian word, so the table uses no fuzzy matching.
nonisolated enum EnglishPronunciations {
    /// Only after a joined “зе” or “зэ”. Standalone Russian nouns keep their original spelling.
    static let articleNouns = [
        "логи": "logs", "логс": "logs", "логз": "logs", "линк": "link", "файл": "file",
        "репорт": "report", "рипорт": "report", "документ": "document", "имейл": "email", "ноутс": "notes"
    ]

    /// Russian words, short syllables, names and ambiguous loans may complete an
    /// English sentence but cannot trigger an English suggestion on their own.
    static let ambiguous: [String: String] = [
        "ай": "I", "ми": "me", "ю": "you", "ви": "we", "хи": "he", "ши": "she", "ит": "it", "май": "my",
        "йор": "your", "ёр": "your", "ас": "us", "из": "is", "ар": "are", "э": "a", "эн": "an", "зе": "the",
        "зи": "the", "ту": "to", "то": "to", "ин": "in", "он": "on", "ат": "at", "бай": "by", "фор": "for",
        "энд": "and", "ор": "or", "бат": "but", "би": "be", "кен": "can", "вот": "what",
        "вэн": "when", "ху": "who", "го": "go", "лук": "look", "лайк": "like", "кол": "call", "колл": "call",
        "чек": "check", "код": "code", "файл": "file", "текст": "text", "тест": "test", "чат": "chat",
        "банк": "bank", "пул": "pull", "баг": "bug", "план": "plan", "стоп": "stop", "старт": "start",
        "сайт": "site", "том": "Tom", "виктор": "Victor", "алекс": "Alex", "джон": "John", "майк": "Mike",
        "анна": "Anna", "мит": "meet", "документ": "document", "зэ": "the", "хим": "him", "хэр": "her",
        "йоур": "your", "юр": "your", "эм": "am", "воз": "was", "ов": "of", "оф": "off", "нот": "not", "эй": "a",
        "сам": "some", "ван": "one", "тен": "ten", "ланч": "lunch", "кап": "cup", "стор": "store",
        "проект": "project", "делит": "delete", "браузер": "browser", "реди": "ready"
    ]

    static let words: [String: String] = [
        "айм": "I'm", "айл": "I'll", "айв": "I've", "уи": "we", "зей": "they", "зэй": "they", "зэм": "them",
        "зем": "them", "итс": "it's", "хиз": "his", "ауэр": "our", "аур": "our", "зис": "this", "дис": "this",
        "зэт": "that", "зет": "that", "зиз": "these", "зоуз": "those", "эврисинг": "everything",
        "эвритинг": "everything", "самсинг": "something", "самтинг": "something", "энифинг": "anything",
        "эвриван": "everyone", "хэллоу": "hello", "хеллоу": "hello", "хэлло": "hello", "хелло": "hello",
        "хай": "hi", "плиз": "please", "плис": "please", "плийз": "please", "плииз": "please", "сори": "sorry",
        "сорри": "sorry", "сэнк": "thank", "тенк": "thank", "тэнк": "thank", "сенк": "thank", "сэнкс": "thanks",
        "сенкс": "thanks", "тэнкс": "thanks", "хелп": "help", "хэлп": "help", "мач": "much", "вери": "very",
        "вэри": "very", "вэлкам": "welcome", "велкам": "welcome", "гуд": "good", "морнинг": "morning",
        "найт": "night", "ивнинг": "evening", "йес": "yes", "йэс": "yes", "окей": "okay", "шур": "sure",
        "найс": "nice", "грейт": "great", "хэппи": "happy", "беттер": "better", "бэттер": "better",
        "бест": "best", "хау": "how", "уот": "what", "вэр": "where", "уэр": "where", "вен": "when",
        "уэн": "when", "вай": "why", "уай": "why", "вич": "which", "уич": "which", "уиз": "with", "виз": "with",
        "фром": "from", "эбаут": "about", "эфтер": "after", "афтер": "after", "бифор": "before",
        "бикоз": "because", "гив": "give", "гет": "get", "гэт": "get", "хэв": "have", "хев": "have",
        "хэз": "has", "вил": "will", "уил": "will", "вуд": "would", "куд": "could", "шуд": "should",
        "кэн": "can", "кэнт": "can't", "кэннот": "cannot", "донт": "don't", "доунт": "don't", "даз": "does",
        "ду": "do", "дид": "did", "нид": "need", "нидед": "needed", "летс": "let's", "лэтс": "let's", "лэт": "let",
        "телл": "tell", "тэл": "tell", "сэй": "say", "сэнд": "send", "сенд": "send", "сент": "send",
        "сент-ми": "send me", "сенд-ми": "send me", "синд": "send", "опен": "open", "оупен": "open",
        "чэк": "check", "мейк": "make", "мэйк": "make", "квик": "quick", "ворк": "work", "уорк": "work",
        "вёрк": "work", "воркинг": "working", "уоркинг": "working", "вёркинг": "working", "воркс": "works",
        "вейт": "wait", "вэйт": "wait", "юз": "use", "юзинг": "using", "трай": "try", "эген": "again",
        "эгейн": "again", "спик": "speak", "спикинг": "speaking", "инглиш": "English", "рашн": "Russian",
        "пипл": "people", "нейм": "name", "нэйм": "name", "френд": "friend", "фрэнд": "friend", "хоуп": "hope",
        "андерстенд": "understand", "андерстэнд": "understand", "вотч": "watch", "стади": "study",
        "тудэй": "today", "тудей": "today", "тумороу": "tomorrow", "туморроу": "tomorrow", "туморро": "tomorrow",
        "йестедей": "yesterday", "нау": "now", "райт": "right", "лейтер": "later", "лэйтер": "later",
        "сун": "soon", "некст": "next", "ласт": "last", "уик": "week", "вик": "week", "уикенд": "weekend",
        "тайм": "time", "дэй": "day", "дей": "day", "мандей": "Monday", "мандэй": "Monday", "тьюздей": "Tuesday",
        "тьюздэй": "Tuesday", "уэнсдей": "Wednesday", "венсдей": "Wednesday", "сёрсдей": "Thursday",
        "фрайдей": "Friday", "фрайдэй": "Friday", "фрайди": "Friday", "сатердей": "Saturday", "сандэй": "Sunday",
        "сандей": "Sunday", "рид": "read", "файнд": "find", "линк": "link", "линик": "link", "митинг": "meeting",
        "месседж": "message", "мессидж": "message", "имейл": "email", "имэйл": "email", "мейл": "mail",
        "ноутс": "notes", "репорт": "report", "рипорт": "report", "докьюмент": "document", "тим": "team",
        "инвайт": "invite", "апдейт": "update", "апдэйт": "update", "релиз": "release", "билд": "build",
        "фикс": "fix", "реквест": "request", "риквест": "request", "ревью": "review", "ривью": "review",
        "брэнч": "branch", "бранч": "branch", "мердж": "merge", "пуш": "push", "бэкап": "backup",
        "фидбек": "feedback", "фидбэк": "feedback", "тестинг": "testing", "продакшн": "production",
        "редди": "ready", "рэди": "ready", "лэйтест": "latest", "лейтест": "latest", "нью": "new",
        "вёржн": "version", "кейборд": "keyboard", "киборд": "keyboard", "дивайс": "device", "имидж": "image",
        "пейдж": "page", "пэйдж": "page", "зэр": "there", "зэа": "there", "зэрс": "there's", "изент": "isn't",
        "изнт": "isn't", "диднт": "didn't", "дазнт": "doesn't", "хав": "have", "хэд": "had", "бийн": "been",
        "бинг": "being", "дуинг": "doing", "гоу": "go", "гоинг": "going", "гоуинг": "going", "кам": "come",
        "каминг": "coming", "вэй": "way", "мув": "move", "си": "see", "сей": "say", "сэд": "said",
        "толд": "told", "ноун": "known", "шоу": "show", "финк": "think", "хир": "here", "хия": "here",
        "бэк": "back", "бэкэнд": "backend", "мор": "more", "фью": "few", "олл": "all", "джаст": "just",
        "рели": "really", "рили": "really", "изи": "easy", "эниван": "anyone", "эниуан": "anyone",
        "ивен": "even", "стилл": "still", "элс": "else", "томорроу": "tomorrow", "томороу": "tomorrow",
        "туморо": "tomorrow", "уан": "one", "файв": "five", "минитс": "minutes", "минутс": "minutes",
        "минит": "minute", "ауэрс": "hours", "секондс": "seconds", "лейт": "late", "митингс": "meetings",
        "скеджул": "schedule", "шедьюл": "schedule", "скедьюл": "schedule", "коллинг": "calling",
        "кофи": "coffee", "коффи": "coffee", "лав": "love", "хоум": "home", "оффис": "office",
        "квесчен": "question", "квестчен": "question", "квесчн": "question", "проблэм": "problem",
        "инбокс": "inbox", "делитед": "deleted", "рефреш": "refresh", "апп": "app", "апликейшн": "application",
        "сейв": "save", "логс": "logs", "логз": "logs", "чейнджес": "changes", "мерж": "merge",
        "типинг": "typing", "драфт": "draft", "финиш": "finish", "финишт": "finished", "клоуз": "close",
        "раннинг": "running", "шэр": "share", "шер": "share", "слайдс": "slides", "слайдз": "slides",
        "инфо": "info", "аплоуд": "upload", "даунлоуд": "download", "билдинг": "building", "инстол": "install",
        "клин": "clean", "аппрув": "approve", "дедлайн": "deadline", "дэдлайн": "deadline"
    ]
}
