import Foundation

extension WhatsNew {
    static let bilingualTyping = WhatsNewRelease(version: "1.0.0", minimumBuild: 17, items: [
        WhatsNewItem(
            symbol: "arrow.left.arrow.right", title: "Fix Layout",
            detail: """
            Typed Ghbdtn instead of Привет? Tap Quick Fix, then Fix Layout. \
            Choose the Russian layout and review the result before applying.
            """
        ),
        WhatsNewItem(
            symbol: "text.badge.checkmark", title: "More Russian grammar checks",
            detail: """
            Try Quick Fix on “письмо была отправлена”. It suggests “письмо было отправлено” \
            even without the Russian pack.
            """
        ),
        WhatsNewItem(
            symbol: "keyboard", title: "Russian autocorrect",
            detail: """
            Missed the last key in спасибо? Autocorrect can now keep the whole word \
            when you tap a nearby letter.
            """
        ),
        WhatsNewItem(
            symbol: "accessibility", title: "Type with VoiceOver",
            detail: """
            Explore letters, numbers and symbols one key at a time. \
            Use the Actions rotor on е for ё and on ь for ъ.
            """
        ),
        WhatsNewItem(
            symbol: "stopwatch", title: "Guided dictation test",
            detail: """
            In Dictation → Keyboard diagnostics, compare the wait after Stop \
            for two readings of the same sentence.
            """
        )
    ])
}
