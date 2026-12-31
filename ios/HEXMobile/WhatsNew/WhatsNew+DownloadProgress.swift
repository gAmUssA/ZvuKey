import Foundation

extension WhatsNew {
    static let downloadProgress = WhatsNewRelease(
        version: "1.0.0", minimumBuild: 21,
        items: [
            WhatsNewItem(
                symbol: "arrow.down.circle",
                title: "Model download progress",
                detail: """
                Large downloads like GigaAM Multilingual v2 could stay at 0% while data was arriving. \
                You can now see how much has downloaded and when verification starts.
                """
            ),
            WhatsNewItem(
                symbol: "checkmark.circle",
                title: "Choose when to switch",
                detail: """
                Keep ZvuKey open during the download. When GigaAM appears under Installed, \
                tap Use to switch to it. Downloading alone keeps your current model.
                """
            )
        ]
    )
}
