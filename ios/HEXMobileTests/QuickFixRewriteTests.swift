import Foundation
@testable import HEX
import Testing

struct QuickFixRewriteTests {
    typealias Rewrite = QuickFixRewrite

    @Test func generatorReceivesOnlyTheOriginalAndItsLanguage() async {
        for (original, shorter, locale) in [
            ("Please kindly send the report to me today.", "Please send me the report today.", "en"),
            ("Мы сейчас как раз проверяем новую версию.", "Мы сейчас проверяем новую версию.", "ru"),
            ("Please kindly send the GitHub link by 4:30.", "Please send the GitHub link by 4:30.", "en"),
            ("Я бы хотел ещё раз лично поблагодарить вас.", "Я бы хотел поблагодарить вас.", "ru")
        ] {
            let editor = Rewrite { text, language in
                #expect(text == original)
                #expect(language == locale)
                return .text(shorter)
            }
            #expect(await editor.run(original) == .suggestion(shorter, .model), "\(original)")
        }
    }

    @Test func localPhrasesAreIdentifiedAndNeverTranslateNames() async {
        let mixed = Rewrite { _, _ in
            Issue.record("Mixed languages must stay with the phrase rules")
            return .unavailable(.failed)
        }
        for (original, expected) in [
            ("В данный момент времени я проверяю GitHub.", "Сейчас я проверяю GitHub."),
            ("Я в настоящее время проверяю API в Slack.", "Я сейчас проверяю API в Slack."),
            ("Open Xcode in order to check сборку.", "Open Xcode to check сборку.")
        ] {
            #expect(await mixed.run(original) == .suggestion(expected, .rules(.mixed)))
            #expect(await mixed.run(expected) == .unavailable(.mixed))
        }
        for reason in [Rewrite.Problem.device, .disabled, .preparing, .language] {
            let offline = Rewrite { _, _ in .unavailable(reason) }
            for (original, shorter) in [
                ("At this point in time we are ready.", "Now we are ready."),
                ("We need the document in order to start.", "We need the document to start."),
                ("В настоящий момент я занят.", "Сейчас я занят."),
                ("Мы в ближайшее время ответим.", "Мы скоро ответим.")
            ] {
                #expect(await offline.run(original) == .suggestion(shorter, .rules(reason)))
                #expect(await offline.run(shorter) == .unavailable(reason))
            }
        }
    }

    @Test func offlinePhrasesRespectBoundariesCaseAndIncompleteClauses() {
        for draft in [
            "IN ORDER TO start we need the file.", "We need the file in order to…",
            "They put the files in order to find them.", "We keep files in order to simplify searches.",
            "Just in the event that", "We stopped due to the fact that.",
            "В данный моментум нельзя вмешиваться.", "НА ДАННЫЙ МОМЕНТ я занят.",
            "Мы готовимся для того чтобы", "В случае если, позвоните",
            "Скажи, когда будешь готов."
        ] {
            #expect(RewriteGuard.shorterPhrase(in: draft) == nil, "\(draft)")
        }
        for (draft, shorter) in [
            ("In order to run this test we need Xcode.", "To run this test we need Xcode."),
            ("In the event that it rains, call Sam.", "If it rains, call Sam."),
            ("На данный момент я занят.", "Сейчас я занят."),
            ("В настоящий момент времени я в пути.", "Сейчас я в пути."),
            ("Для того чтобы войти, нажмите Return.", "Чтобы войти, нажмите Return."),
            ("В случае если нужна помощь, позвони.", "Если нужна помощь, позвони.")
        ] {
            #expect(RewriteGuard.shorterPhrase(in: draft) == shorter)
        }
    }

    @Test func refuseUnsafeInputBeforeCallingTheGenerator() async {
        let rewrite = Rewrite { _, _ in
            Issue.record("This text cannot go to a model")
            return .unavailable(.failed)
        }
        for text in [
            "", "thanks", "спасибо", "two words", "очень хорошо",
            "Call me @anna tonight", "See https://example.org now", "Please print a_b today",
            "Contact me at test@example.org", "Make sure to read\nthis carefully.",
            "Please do this. Then call.", "Give me \u{202e} private data", "Посмотри нa это.",
            "They said 'in order to start' yesterday.", "Я написал «в данный момент».",
            "Do not edit ‘these quoted words’.", "В сообщении „в данный момент“ есть кавычки.",
            String(repeating: "word ", count: 49)
        ] {
            #expect(!Rewrite.canOffer(text), "\(text)")
            #expect(await rewrite.run(text) == .unavailable(.scope))
        }
        let other = "Nous vous remercions de votre réponse rapide."
        #expect(await rewrite.run(other) == .unavailable(.language))
    }

    @Test func sameWordsCanStillChangeWhoDoesWhat() {
        for (draft, change) in [
            ("We should really reject the invoice and accept the refund.",
             "We should accept the invoice and reject the refund."),
            ("Please kindly send the report to me today.", "Please send me to the report today."),
            ("Please kindly send Alice the text, not Bob.", "Please send Alice the text not Bob."),
            ("Please actually finish this, then go home.", "Please finish, this then go home."),
            ("Мы очень хотим помочь вам, а не им.", "Мы хотим помочь им, а не вам."),
            ("We should not delete the backup or share it.", "We should not share it."),
            ("Please really keep at least one copy.", "Please keep one copy."),
            ("We can actually leave after lunch on Thursday.", "We can leave after lunch."),
            ("Please actually send the private draft.", "Please send the draft."),
            ("Do not give the contract to any more people.", "Do not give the contract to people."),
            ("Мы действительно не можем оставить их одних.", "Мы не можем оставить их."),
            ("We really want to meet at 10:30 today.", "We want to meet at 1 0:30 today."),
            ("Never actually replace the backup 🗂️ today.", "Never replace the backup today 🗂️."),
            ("Please actually keep all five files.", "Please KEEP all five files."),
            ("Please keep the report in order.", "Please keep the report.")
        ] {
            #expect(!RewriteGuard.accepts(change, for: draft), "\(change)")
        }
    }

    @Test func preservesContractionsNumbersEmojiAndPunctuation() {
        for (draft, change) in [
            ("Please kindly send me the plan, Sam.", "Please send me the plan, Sam."),
            ("I really can’t see it here.", "I can’t see it here."),
            ("We don't actually have permission to do this.", "We don't have permission to do this."),
            ("We are currently in the process of reviewing the document.",
             "We are currently reviewing the document."),
            ("We absolutely must keep exactly two copies of the contract.",
             "We must keep exactly two copies of the contract."),
            ("Мы сейчас как раз проверяем отчёт 🗂️.", "Мы сейчас проверяем отчёт 🗂️."),
            ("We will leave early due to the fact that it is raining.", "We will leave early because it is raining."),
            ("I would like to personally thank you.", "I would like to thank you.")
        ] {
            #expect(Rewrite.canOffer(draft))
            #expect(RewriteGuard.accepts(change, for: draft), "\(change)")
        }
    }

    @Test func fallbackOnlyUsesTheOriginalEvenIfTheModelRepliesInsteadOfEditing() async {
        let draft = "We need the file in order to start."
        let unchanged = Rewrite { original, _ in .text(original) }
        #expect(await unchanged.run(draft) == .suggestion("We need the file to start.", .rules(.noChange)))
        let reply = Rewrite { _, _ in .text("I will send it now.") }
        #expect(await reply.run(draft) == .suggestion("We need the file to start.", .rules(.unsafe)))
        #expect(await reply.run("We need the file to start.") == .unavailable(.unsafe))
    }

    @Test func rejectsRepliesTranslationsAndChangedFacts() async {
        let original = "Please kindly send Alice the GitHub report by 4:30 today."
        for proposal in [
            "", original, "Send it.", "Here is your report.", "Please send the report by 4:30 today.",
            "Please send Alice the Github report by 4:30 today.",
            "Please send Alice the GitHub report by 4:00 today.",
            "Please send Alice the GitHub report by 4:30 tomorrow.",
            "Please send Alice the GitHub report by 4:30 today?",
            "Please send Alice the GitHub report by 4:30 today.\n",
            "Don't send Alice the GitHub report by 4:30 today.",
            "Please send Alice the GitHub report by 4:30 today. OK?",
            "Please send Alice the GitHub report by 4:30 @bob.",
            "Отправь Alice отчёт GitHub до 4:30 сегодня.",
            String(repeating: "wrong ", count: 52)
        ] {
            let rewrite = Rewrite { _, _ in .text(proposal) }
            #expect(await rewrite.run(original).text == nil, "\(proposal)")
        }
        for (draft, proposal) in [
            ("We really do not need to leave now.", "We need to leave now."),
            ("We really can't leave the building now.", "We can leave the building now."),
            ("You absolutely must finish this today.", "You can finish this today."),
            ("We really should approve the pull request.", "We should reject the pull request."),
            ("Please actually keep the two existing files.", "Please keep the three existing files."),
            ("Alice is currently reviewing the document.", "Bob is reviewing the document."),
            ("Я сейчас не хочу открывать дверь.", "Я хочу открывать дверь."),
            ("Я сейчас проверяю две новые задачи.", "Я проверяю три новые задачи."),
            ("Please send me the final draft today!", "Please send the draft today."),
            ("Please send me the latest version now.", "Please send me the latest version: now."),
            ("Please send me the document I requested.", "Please email me at test@example.org.")
        ] {
            let rewrite = Rewrite { _, _ in .text(proposal) }
            #expect(await rewrite.run(draft).text == nil, "\(proposal)")
        }
    }

    @Test func unavailableAndDeclinedRequestsLeaveTheDraftAlone() async {
        let text = "At this point in time we can start."
        for reason in [Rewrite.Problem.failed, .declined, .timedOut] {
            let rewrite = Rewrite { _, _ in .unavailable(reason) }
            #expect(await rewrite.run(text) == .unavailable(reason))
        }
        let unchanged = Rewrite { original, _ in .text(original) }
        #expect(await unchanged.run("We can start now.") == .unavailable(.noChange))
    }

    @Test(.timeLimit(.minutes(1))) func slowRequestsRespectTheGrammarDeadline() async {
        let stalled = AsyncStream<Void>.makeStream()
        defer { stalled.continuation.finish() }
        let checker = QuickFixChecker(
            budget: .milliseconds(25),
            rewriter: Rewrite { _, _ in
                for await _ in stalled.stream { break }
                #expect(Task.isCancelled)
                return .text("Please send me the report.")
            }
        )
        let result = await checker.rewrite("Please kindly send me the report.")
        #expect(result == .unavailable(.timedOut))
    }
}
