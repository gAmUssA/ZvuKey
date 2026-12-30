import Foundation

extension WhatsNew {
    static let tinyASR = WhatsNewRelease(version: "1.0.0", minimumBuild: 18, items: [
        WhatsNewItem(
            symbol: "waveform", title: "TinyASR Lite (Experimental)",
            detail: """
            On iOS 26 or later, open Dictation → TinyASR Lite to download the optional 35 MB pack. \
            Choose Russian, English or Ukrainian. Your usual model stays selected until you choose a language.
            """
        ),
        WhatsNewItem(
            symbol: "globe", title: "Switch dictation languages",
            detail: """
            End the mic session in ZvuKey. On the full keyboard, slide from the waveform and tap Language. \
            Tap the waveform to dictate, then tap the checkmark to insert the text.
            """
        ),
        WhatsNewItem(
            symbol: "checkmark.circle", title: "Finish short recordings",
            detail: """
            When the keyboard starts the microphone, tap Done or the checkmark as soon as you finish speaking. \
            You can tap while the meter is still starting.
            """
        ),
        WhatsNewItem(
            symbol: "delete.left", title: "Delete slider",
            detail: """
            Turn on Delete slider in Labs → Typing. On the full keyboard, slide left from Delete to preview words. \
            Lift to delete or slide back to cancel.
            """
        )
    ])
}
