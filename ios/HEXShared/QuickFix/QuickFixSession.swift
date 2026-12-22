import Combine
import Foundation

/// A short-lived request and, after Apply, one undo. Never observes keystrokes to start work.
@MainActor
final class QuickFixSession: ObservableObject {
    enum Phase: Equatable {
        case idle
        case checking
        case unavailable(QuickFixEdit.Unavailable)
        case result(QuickFixChecker.Result)
        case applied

        var showsPanel: Bool {
            switch self {
            case .idle, .applied: false
            case .checking, .unavailable, .result: true
            }
        }
    }

    @Published private(set) var phase = Phase.idle
    @Published private(set) var offered = false
    private(set) var edit: QuickFixEdit?
    private let target: KeyboardTextTarget
    private let checker: QuickFixChecker
    private var task: Task<Void, Never>?
    private var applied: String?
    private var writing = false
    weak var engine: FullKeyboardEngine?
    var onChange: (() -> Void)?
    var onEdit: (() -> Void)?

    init(target: KeyboardTextTarget, checker: QuickFixChecker = QuickFixChecker()) {
        self.target = target
        self.checker = checker
    }

    deinit { task?.cancel() }

    /// Dismiss stale reviews on host callbacks. Apply and Undo also validate synchronously
    /// for apps that move the cursor or change the field without a callback.
    func refresh() {
        guard !writing else { return }
        let available = QuickFixEdit.offered(in: target)
        if offered != available { offered = available }
        if !available || edit?.matches(target, applied: applied) == false {
            dismiss()
        }
    }

    func tap() {
        if phase == .applied {
            if let applied { write(applied, undo: true) }
            return
        }
        guard phase == .idle, QuickFixEdit.offered(in: target) else { return }
        do {
            let captured = try QuickFixEdit(capturing: target)
            edit = captured
            transition(to: .checking)
            task = Task { [weak self, checker, text = captured.text] in
                let result = await checker.check(text)
                guard !Task.isCancelled, let self else { return }
                guard self.edit?.matches(self.target) == true else { return self.dismiss() }
                self.transition(to: .result(result))
            }
        } catch {
            transition(to: .unavailable(error))
        }
    }

    func preview(_ choice: String) {
        guard case .result(let result) = phase, result.choices.contains(choice) else { return }
        guard edit?.matches(target) == true else { return dismiss() }
        phase = .result(.init(correction: choice, source: result.source, choices: result.choices))
    }

    func apply() {
        guard case .result(let result) = phase, let correction = result.correction else { return }
        write(correction, undo: false)
    }

    private func write(_ correction: String, undo: Bool) {
        guard !writing, let edit else { return }
        writing = true
        let wrote: Bool
        if let engine {
            wrote = engine.withOwnEdit { edit.replace(in: target, with: correction, undo: undo) }
        } else {
            wrote = edit.replace(in: target, with: correction, undo: undo)
        }
        writing = false
        if wrote && !undo {
            applied = correction
            transition(to: .applied)
            task = Task { [weak self] in
                try? await Task.sleep(for: .seconds(20))
                if !Task.isCancelled { self?.dismiss() }
            }
        } else {
            dismiss()
        }
        if wrote { onEdit?() }
    }

    func dismiss() {
        guard phase != .idle else { return }
        task?.cancel()
        task = nil
        edit = nil
        applied = nil
        transition(to: .idle)
    }

    private func transition(to next: Phase) {
        phase = next
        onChange?()
    }
}
