import Foundation

extension WhatsNew {
    static let symbolShortcuts = WhatsNewRelease(
        version: "1.0.0", minimumBuild: 22,
        items: [
            WhatsNewItem(
                symbol: "keyboard",
                title: "Hide corner hints",
                detail: """
                Prefer plain English keys? Open Keyboard → Full → Placement and turn off Show corner hints. \
                Russian layouts keep their hints.
                """
            ),
            WhatsNewItem(
                symbol: "hand.tap",
                title: "Two ways to type a symbol",
                detail: """
                Hold an English key or flick down like on iPad. Both shortcuts work with hidden hints. \
                Tap Try ZvuKey to practice.
                """
            )
        ],
        practiceLesson: .flicks
    )
}
