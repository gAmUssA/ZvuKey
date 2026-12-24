import Foundation

/// A review can insert punctuation, capitalize sentence starts and apply a small
/// allowlist of technical spellings. No decoder can supply replacement text.
nonisolated struct RussianDictationReview: Sendable {
    private struct Word: Sendable {
        var text: String
        var mark: String

        init(_ token: Substring) {
            if let last = token.last, ".,?!".contains(last) {
                text = String(token.dropLast())
                mark = String(last)
            } else {
                text = String(token)
                mark = ""
            }
        }
    }

    private let original: String
    private let options: RussianReviewOptions
    private let words: [Word]
    // The model has no input for existing punctuation. Reconstructing a sentence
    // after removing a comma can place a second comma in the wrong clause.
    var modelInput: [String] {
        guard words.dropLast().allSatisfy({ $0.mark.isEmpty }) else { return [] }
        return words.map { $0.text.lowercased() }
    }

    init?(_ text: String, options: RussianReviewOptions) {
        // Exclude lists, identifiers, numbers, links and mixed-script tokens. One
        // Russian name in an English sentence is not enough to select this pass.
        guard QuickFixChecker.fits(text), !QuickFixChecker.containsLiteral(text),
              text.range(of: #"\A(?:[А-Яа-яЁё]+|[A-Za-z]+)(?:[,.!?]? (?:[А-Яа-яЁё]+|[A-Za-z]+))+[.!?]?\z"#,
                         options: .regularExpression) != nil else { return nil }
        let parts = text.split(separator: " ")
        let russian = parts.count { $0.first?.isASCII == false }
        guard russian >= 2, russian * 2 + 1 >= parts.count, parts.count <= 40,
              parts.allSatisfy({ $0.count <= 40 }) else { return nil }

        self.original = text
        self.options = options
        let punctuated = RussianLocalGrammar.insertingCommas(in: text)
        let tokens = punctuated.split(separator: " ").map(Word.init)
        words = options.developerTerms ? Self.spellTerms(tokens) : tokens
    }

    func suggestion(marks: [Int32] = []) -> String? {
        var tokens = words
        let last = tokens.count - 1
        let model = marks.count == tokens.count && !modelInput.isEmpty
        for index in tokens.indices {
            var token = tokens[index]
            if options.capitalize, index == 0 || [".", "!", "?"].contains(tokens[index - 1].mark),
               let first = token.text.first, !first.isASCII, first.isLowercase {
                token.text = first.uppercased() + token.text.dropFirst()
            }
            // Never remove existing punctuation. The only replaceable mark is an
            // automatic final period added by the Polished formatter.
            if index < last, model, marks[index] == 1, token.mark.isEmpty {
                token.mark = ","
            }
            if index == last, token.mark.isEmpty || (token.mark == "." && options.mayReplacePeriod) {
                if (model && marks[index] == 2) || directQuestion {
                    token.mark = "?"
                } else if options.endsWithPeriod {
                    token.mark = "."
                }
            }
            tokens[index] = token
        }
        let suggestion = tokens.map { $0.text + $0.mark }.joined(separator: " ")
        return suggestion != original && QuickFixChecker.fits(suggestion) ? suggestion : nil
    }

    private var directQuestion: Bool {
        guard words.dropLast().allSatisfy({ $0.mark.isEmpty || $0.mark == "," }) else {
            return false
        }
        var phrase = words.map { $0.text.lowercased() }
        if phrase.count >= 3, ["можно", "есть"].contains(phrase[0]), phrase[1] == "ли",
           words.dropLast().allSatisfy({ $0.mark.isEmpty }) {
            return true
        }
        if phrase.count > 2, ["скажи", "скажите", "подскажи", "подскажите"].contains(phrase[0]),
           phrase[1] == "пожалуйста" {
            phrase.removeFirst(2)
        }
        if ["сколько времени", "сколько сейчас времени"].contains(phrase.joined(separator: " ")) {
            return true
        }
        if let first = phrase.first, ["привет", "здравствуйте", "здравствуй"].contains(first) {
            phrase.removeFirst()
        }
        return ["как дела", "как у тебя дела", "как у вас дела", "как ты", "как вы"]
            .contains(phrase.joined(separator: " "))
    }

    private static let terms: [String: String] = [
        "гитхаб": "GitHub", "гит хаб": "GitHub", "github": "GitHub", "git hub": "GitHub",
        "докер": "Docker", "docker": "Docker", "кубернетес": "Kubernetes", "kubernetes": "Kubernetes",
        "икскод": "Xcode", "икс код": "Xcode", "xcode": "Xcode", "свифт": "Swift", "swift": "Swift",
        "пайтон": "Python", "python": "Python",
        "тестфлайт": "TestFlight", "тест флайт": "TestFlight", "test flight": "TestFlight",
        "testflight": "TestFlight", "джира": "Jira", "jira": "Jira", "slack": "Slack", "zoom": "Zoom",
        "айфон": "iPhone", "iphone": "iPhone", "ios": "iOS", "macos": "macOS", "api": "API"
    ]

    static func developerTerm(_ word: String) -> String? { terms[word] }

    private static func spellTerms(_ tokens: [Word]) -> [Word] {
        var output: [Word] = []
        for var word in tokens {
            let key = word.text.lowercased()
            let plain = word.text == key || word.text == key.capitalized
            if plain, let previous = output.last, previous.mark.isEmpty,
               previous.text == previous.text.lowercased() || previous.text == previous.text.capitalized,
               let pair = terms[previous.text.lowercased() + " " + key] {
                output.removeLast()
                word.text = pair
            } else if plain, let canonical = terms[key] {
                word.text = canonical
            }
            output.append(word)
        }
        return output
    }
}
