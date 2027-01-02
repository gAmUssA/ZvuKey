import SwiftUI
import UIKit

/// A TestFlight build can add features without changing the marketing version.
struct WhatsNewRelease: Identifiable, Equatable {
    let version: String
    var minimumBuild = 0
    let items: [WhatsNewItem]
    var practiceLesson: PracticeLesson = .phonetic
    var id: String { minimumBuild > 0 ? "\(version)+\(minimumBuild)" : version }
}

struct WhatsNewItem: Identifiable, Equatable {
    let symbol: String
    let title: LocalizedStringResource
    let detail: LocalizedStringResource

    var id: String { symbol }
}

/// What else is going on when What's new could show.
struct WhatsNewMoment: Equatable {
    /// A link opened Hex since it last came to the front: the keyboard's hand-off or Open Hex,
    /// a words file, setup.
    var openedByLink = false
    var shownThisLaunch = false
    var setupSheet = false
    /// A Settings page over Home.
    var settingsPage = false
    /// Anything presented over Home: a words file's review, Safari, Send feedback.
    var presenting = false
    /// Recording, transcribing, or asking for the microphone.
    var dictationBusy = false
    var active = true
}

/// What's new, shown once in a sheet over Home on the first plain open after an update that
/// brings a list; never on a first run (onboarding is), never from a link, and never again
/// once it has shown. Home's What's new row opens it any time.
@MainActor
enum WhatsNew {
    static let releases: [WhatsNewRelease] = [
        dictationMenu, mobileData, symbolShortcuts, downloadProgress, rumble, tinyASR,
        bilingualTyping, modelFiles, englishRecording, keypadUpdate
    ] + (CompactUltraModel.included ? [compactTrial] : []) + [
        reviewUpdate,
        WhatsNewRelease(version: "1.0.0", minimumBuild: 10, items: [
            WhatsNewItem(
                symbol: "textformat.abc",
                title: "English spelling suggestions",
                detail: """
                    With English spelling on, tap Review to see suggestions like “деплойment” → “deployment”. \
                    Tap Apply to change the text.
                    """
            ),
            WhatsNewItem(
                symbol: "mic.slash",
                title: "Turn off the mic during startup",
                detail: """
                    If you switch Keep mic warm to Off while the microphone is starting, it stays off.
                    """
            ),
            WhatsNewItem(
                symbol: "waveform",
                title: "Long GigaAM recordings",
                detail: """
                    In the app, GigaAM now reads long recordings one phrase at a time. \
                    Pausing between sentences helps it use less memory.
                    """
            )
        ]),
        WhatsNewRelease(version: "1.0.0", minimumBuild: 9, items: [
            WhatsNewItem(
                symbol: "waveform",
                title: "English only",
                detail: """
                    For full sentences in English, turn on English only in Dictation. \
                    On the keyboard, slide from the waveform to Language. \
                    Turn the shortcut off to bring back your previous model and language.
                    """
            ),
            WhatsNewItem(
                symbol: "checkmark.bubble",
                title: "Which model heard you?",
                detail: """
                    After dictating, look beside Undo for the model name. Tap it for details. \
                    Apple Speech means your iPhone used its own speech recognizer.
                    """
            ),
            WhatsNewItem(
                symbol: "globe",
                title: "Parakeet V2 and Parakeet Ultra",
                detail: """
                    On supported iPhones, choose Parakeet V2 for English or Parakeet Ultra for 25 languages. \
                    For sentences that mix Russian and English, try GigaAM Multilingual v2.
                    """
            )
        ]),
        WhatsNewRelease(version: "1.0.0", minimumBuild: 8, items: [
            WhatsNewItem(
                symbol: "textformat.abc",
                title: "English spelling after dictation",
                detail: """
                    Tap Review to see a suggestion like “фрайдей” → “Friday” in an English sentence. \
                    Tap Apply to accept or × to keep the original.
                    """
            ),
            WhatsNewItem(
                symbol: "switch.2",
                title: "Turn on suggestions",
                detail: """
                    In Dictation → Dictation review, turn on Review after dictation and English spelling.
                    """
            )
        ]),
        WhatsNewRelease(version: "1.0.0", minimumBuild: 7, items: [
            WhatsNewItem(
                symbol: "waveform",
                title: "Russian dictation review",
                detail: """
                    Turn on Russian dictation review in Dictation. Tap Review above the keys to check \
                    punctuation and optional spellings like GitHub. Tap Apply to accept.
                    """
            ),
            WhatsNewItem(
                symbol: "text.badge.checkmark",
                title: "More Russian grammar checks",
                detail: """
                    Try “Мне нужно три билет.” Quick Fix suggests “Мне нужно три билета.” \
                    These checks work without a download.
                    """
            ),
            WhatsNewItem(
                symbol: "globe",
                title: "Russian and English",
                detail: """
                    For programming terms, try GigaAM Dev. For more languages, choose Standard speech models, \
                    then Parakeet Ultra in Dictation on a supported iPhone.
                    """
            )
        ]),
        WhatsNewRelease(version: "1.0.0", minimumBuild: 6, items: [
            WhatsNewItem(
                symbol: "text.badge.checkmark",
                title: "Russian spelling",
                detail: """
                    Select малако and tap Quick Fix. Choose молоко, then tap Apply. \
                    Spelling works offline without a download.
                    """
            ),
            WhatsNewItem(
                symbol: "keyboard",
                title: "Russian grammar",
                detail: """
                    Download the optional pack in Keyboard → Quick Fix. Try “Дети играет в парке.” \
                    Look for “Дети играют в парке.” Your text stays on your iPhone.
                    """
            )
        ]),
        WhatsNewRelease(version: "1.0.0", minimumBuild: 5, items: [
            WhatsNewItem(
                symbol: "text.badge.checkmark",
                title: "Quick Fix",
                detail: """
                    Select text or put the cursor at the end of a sentence. Tap Quick Fix in the keyboard to check \
                    grammar. Compare the suggestion with your words before you tap Apply.
                    """
            ),
            WhatsNewItem(
                symbol: "iphone",
                title: "Checked on your iPhone",
                detail: """
                    Quick Fix uses Apple’s on-device model when it supports your text. Basic checks work offline \
                    for common English and Russian mistakes.
                    """
            )
        ]),
        WhatsNewRelease(version: "1.0.0", minimumBuild: 4, items: [
            WhatsNewItem(
                symbol: "keyboard",
                title: "Cyrillic phonetic keys",
                detail: """
                    ЯШЕРТЫ and ЯВЕРТЫ show the letters you type. \
                    Choose Транслит for Latin keys and combinations like sh → ш.
                    """
            ),
            WhatsNewItem(
                symbol: "waveform",
                title: "Choose a side",
                detail: """
                    In Keyboard, choose Full. Under Placement, move the dictation key, \
                    corner hints and word suggestions independently.
                    """
            ),
            WhatsNewItem(
                symbol: "mic",
                title: "Try GigaAM Dev in the keyboard",
                detail: """
                    On iOS 26 or later, download and select Dev in Dictation → Russian and English. \
                    Turn on the experiment to dictate in place when memory allows.
                    """
            )
        ]),
        WhatsNewRelease(version: "1.0.0", minimumBuild: 3, items: [
            WhatsNewItem(
                symbol: "keyboard",
                title: "Russian on Latin keys",
                detail: "Pick ЯШЕРТЫ or ЯВЕРТЫ. The small Cyrillic letter on each key shows what you’ll type."
            ),
            WhatsNewItem(
                symbol: "textformat.abc",
                title: "Transliteration",
                detail: "Choose Транслит for combinations like sh → ш, zh → ж and ya → я."
            ),
            WhatsNewItem(
                symbol: "hand.draw",
                title: "Swipe in Russian",
                detail: "Slide through a word on any Russian layout, even offline. Try shkola for школа on Транслит."
            ),
            WhatsNewItem(
                symbol: "waveform",
                title: "Start with typing",
                detail: "Try the keyboard first. You can set up dictation and download a speech model later."
            )
        ])
    ]

    static let seenKey = "whatsNew.seen"

    /// A later build without a list of its own keeps the previous list for replay.
    static func release(
        forAppVersion version: String, build: Int = 0, in releases: [WhatsNewRelease] = releases
    ) -> WhatsNewRelease? {
        releases.filter { release in
            let order = version.compare(release.version, options: .numeric)
            return order == .orderedDescending || (order == .orderedSame && build >= release.minimumBuild)
        }.max { lhs, rhs in
            let order = lhs.version.compare(rhs.version, options: .numeric)
            return order == .orderedSame ? lhs.minimumBuild < rhs.minimumBuild : order == .orderedAscending
        }
    }

    static var current: WhatsNewRelease? {
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""
        let build = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? ""
        return release(forAppVersion: version, build: Int(build) ?? 0)
    }

    /// The list due at this launch, decided once per process as Home first shows. A first run
    /// (onboarding opened at launch, or resumed) marks the current list seen instead.
    static let dueAtLaunch: WhatsNewRelease? = {
        if snapshotShows { return current }
        guard !OnboardingFixture.isSnapshot else { return nil }
        return decideAtLaunch(current, defaults: .standard, firstRun: OnboardingProgress.launchPage != nil)
    }()

    static func decideAtLaunch(
        _ release: WhatsNewRelease?, defaults: UserDefaults, firstRun: Bool
    ) -> WhatsNewRelease? {
        guard let release else { return nil }
        if firstRun {
            markSeen(release, defaults: defaults)
            return nil
        }
        return defaults.string(forKey: seenKey) == release.id ? nil : release
    }

    /// Only over Home itself, on an open no link asked for, with nothing else going on.
    static func shows(_ due: WhatsNewRelease?, at moment: WhatsNewMoment) -> WhatsNewRelease? {
        guard let due, moment.active, !moment.openedByLink, !moment.shownThisLaunch, !moment.setupSheet,
              !moment.settingsPage, !moment.presenting, !moment.dictationBusy else { return nil }
        return due
    }

    /// Seen as it shows, so a lock or a quit part-way never brings it back.
    static func markSeen(_ release: WhatsNewRelease, defaults: UserDefaults = .standard) {
        defaults.set(release.id, forKey: seenKey)
    }

    /// `--snap-state settings-whats-new`: Home with the sheet open.
    static var snapshotShows: Bool { SettingsSnapshotFixture.scene == "settings-whats-new" }

    /// This process's part of the moment: set by HEXMobileApp (links, back to the background)
    /// and by Home as the sheet shows.
    static var openedByLink = false
    static var shownThisLaunch = false

    static var somethingIsPresented: Bool {
        UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap(\.windows)
            .contains { $0.rootViewController?.presentedViewController != nil }
    }
}

private extension WhatsNew {
    static let englishRecording = WhatsNewRelease(version: "1.0.0", minimumBuild: 15, items: [
        WhatsNewItem(
            symbol: "waveform", title: "English once",
            detail: """
                Slide from the waveform to English once. Speak in English, then tap Done. \
                Your next recording uses your usual settings.
                """
        ),
        WhatsNewItem(
            symbol: "arrow.counterclockwise", title: "Try again in English",
            detail: """
                If GigaAM Dev hears sound but returns no words, tap Try again in English \
                to make a new recording. Tap × to dismiss.
                """
        ),
        WhatsNewItem(
            symbol: "waveform.path.ecg", title: "Keyboard diagnostics",
            detail: """
                Open Dictation → Keyboard diagnostics to check the model, response time and memory \
                for your next recording. You choose whether to share the report.
                """
        )
    ])

    static let keypadUpdate = WhatsNewRelease(version: "1.0.0", minimumBuild: 13, items: [
        WhatsNewItem(
            symbol: "hand.draw",
            title: "Pull down for symbols",
            detail: """
                Pull a letter down a little to type the symbol in its corner. Russian layouts have symbols too. \
                To turn this off, open Keyboard → Key flicks.
                """
        ),
        WhatsNewItem(
            symbol: "circle.grid.3x3.fill",
            title: "A keypad for longer numbers",
            detail: """
                Tap 123, then the key with dots. Tap ABC to go back to letters.
                """
        ),
        WhatsNewItem(
            symbol: "waveform",
            title: "See which model you’re using",
            detail: """
                Dictation now starts with your speech model and where it runs. If you can’t change it yet, \
                the page says why.
                """
        )
    ])

    static let compactTrial = WhatsNewRelease(version: "1.0.0", minimumBuild: 12, items: [
        WhatsNewItem(
            symbol: "waveform",
            title: "Try Compact Ultra",
            detail: """
            Open Settings → Dictation → Compact Ultra. This keyboard experiment is off by default. \
            It needs iOS 26 or later and at least 6 GB of RAM.
            """
        ),
        WhatsNewItem(
            symbol: "arrow.down.circle",
            title: "An optional 605 MB download",
            detail: """
            Keep Parakeet Ultra installed. The extra encoder processes five seconds at a time to \
            reduce peak memory use.
            """
        ),
        WhatsNewItem(
            symbol: "text.bubble",
            title: "Check the name above the keys",
            detail: """
            Look for Compact Ultra after you stop speaking. There’s no live preview. Check for \
            missing or repeated words. Apple Speech may take over.
            """
        )
    ])

    static let reviewUpdate = WhatsNewRelease(version: "1.0.0", minimumBuild: 11, items: [
        WhatsNewItem(
            symbol: "text.badge.minus",
            title: "Shorten a message",
            detail: """
                After Quick Fix, tap Rewrite. Compare the shorter version with your original, \
                then tap Apply or go back to the grammar check.
                """
        ),
        WhatsNewItem(
            symbol: "text.badge.checkmark",
            title: "Russian chat messages",
            detail: """
                Quick Fix can now suggest “вчера дети гуляли в парке” for “вчера дети гулял в парк”. \
                Try it without a pack.
                """
        ),
        WhatsNewItem(
            symbol: "questionmark.bubble",
            title: "Questions and requests",
            detail: """
                After Russian dictation, tap Review to check punctuation in requests like \
                “Когда закончишь, напиши в Slack”.
                """
        )
    ])
}
