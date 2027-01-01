import Foundation

extension WhatsNew {
    static let mobileData = WhatsNewRelease(version: "1.0.0", minimumBuild: 23, items: [
        WhatsNewItem(
            symbol: "stopwatch",
            title: "Test dictation",
            detail: """
            Open Dictation → Test dictation to replay a short recording and see how long the result took. \
            Tap Stats under a Home transcript to check its timing without saving audio.
            """
        ),
        WhatsNewItem(
            symbol: "antenna.radiowaves.left.and.right",
            title: "Mobile data for speech packs",
            detail: """
            Tap Use mobile data once under a speech pack. To save the choice for GigaAM, TinyASR Lite, \
            Rumble and Compact Ultra, turn on Allow cellular downloads in Dictation → Models and downloads.
            """
        ),
        WhatsNewItem(
            symbol: "arrow.down.circle",
            title: "Parakeet downloads",
            detail: """
            When Parakeet is waiting for Wi-Fi, tap Use mobile data on Home or in Dictation. \
            The button shows the model size. Your choice applies only to that download.
            """
        )
    ])
}
