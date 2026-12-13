import UIKit

/// One nearby letter can be a missed Delete. A second finger, another layout
/// or a path out of the immediate neighborhood permanently rules it out.
@MainActor
struct DeleteRetarget {
    let id: Int
    private let revision: Int
    private let cap: CGRect
    private let reach: CGFloat
    private let first: KeyKind
    private var second: KeyKind?

    init?(id: Int, down: CGPoint, engine: FullKeyboardEngine) {
        let layout = engine.layout
        guard layout.layer == .letters, layout.metrics.pad?.isDocked != true, !engine.isSwiping,
              engine.touches.count == 1, engine.touches[id]?.key.character?.first?.isLetter == true,
              let key = layout.hitTest(down), key.character?.first?.isLetter == true,
              let delete = layout.key(.delete) else { return nil }
        let reach = layout.swipePitch * 0.85
        guard FullKeyboardEngine.distance(from: down, to: delete.frame) <= reach else { return nil }
        self.id = id
        revision = engine.layoutRevision
        cap = delete.frame
        self.reach = reach
        first = key.kind
    }

    enum Step { case keep, discard, press }

    mutating func step(at point: CGPoint, engine: FullKeyboardEngine) -> Step {
        guard revision == engine.layoutRevision, engine.activeAccentMenu == nil,
              FullKeyboardEngine.distance(from: point, to: cap) <= reach,
              let key = engine.layout.hitTest(point) else { return .discard }
        if key.kind == .delete {
            // The hit target extends into the gaps. Enter the drawn key itself.
            return cap.contains(point) ? .press : .keep
        }
        guard key.character?.first?.isLetter == true else { return .discard }
        if key.kind != first {
            if let second, second != key.kind { return .discard }
            second = key.kind
        }
        return .keep
    }
}
