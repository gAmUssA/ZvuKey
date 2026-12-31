import Foundation

extension WhatsNew {
    static let rumble = WhatsNewRelease(
        version: "1.0.0", minimumBuild: 19,
        items: [
            WhatsNewItem(
                symbol: "waveform", title: "Rumble 2 Flash (Experimental)",
                detail: """
                    On iOS 26 or later, open Dictation → Rumble 2 Flash to download the optional 440 MB pack. \
                    Choose Russian or English, end the mic session and dictate up to 8 seconds in the keyboard.
                    """
            ),
            WhatsNewItem(
                symbol: "memorychip", title: "Check which model ran",
                detail: """
                    Rumble needs extra memory. For longer recordings or low memory, ZvuKey can try Apple Speech \
                    on this iPhone. Turn on Keyboard diagnostics in Dictation to see which model ran.
                    """
            ),
            WhatsNewItem(
                symbol: "fan", title: "Fewer false replies with GigaAM Dev",
                detail: """
                    GigaAM Dev now checks for speech before turning background noise into words. \
                    Try a fan on its own, then say “да” or “нет”.
                    """
            )
        ])
}
