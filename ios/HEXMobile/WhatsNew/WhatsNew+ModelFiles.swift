import Foundation

extension WhatsNew {
    static let modelFiles = WhatsNewRelease(version: "1.0.0", minimumBuild: 16, items: [
        WhatsNewItem(
            symbol: "internaldrive", title: "Model files",
            detail: """
            In Dictation → Russian and English, tap Model files to see the size of each speech model \
            and Russian language pack.
            """
        ),
        WhatsNewItem(
            symbol: "keyboard", title: "One model, two copies",
            detail: """
            If you use GigaAM Dev in the keyboard, you’ll see a separate copy. \
            Turn off the keyboard switch to remove just that copy.
            """
        )
    ])
}
