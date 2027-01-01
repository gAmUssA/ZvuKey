import Foundation

extension WhatsNew {
    static let mobileData = WhatsNewRelease(version: "1.0.0", minimumBuild: 23, items: [
        WhatsNewItem(
            symbol: "antenna.radiowaves.left.and.right",
            title: "Download without Wi-Fi",
            detail: """
            When Parakeet is waiting for Wi-Fi, tap Use mobile data on Home or in Dictation. \
            The button shows the model size. Your choice applies only to that download.
            """
        ),
        WhatsNewItem(
            symbol: "arrow.down.circle",
            title: "Choose how to download GigaAM",
            detail: "In Dictation → Russian and English, tap Download and choose Wi-Fi only or Allow mobile data."
        )
    ])
}
