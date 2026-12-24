import Combine
import Foundation

/// A short-lived request and, after Apply, one undo. Never observes keystrokes to start work.
@MainActor
final class QuickFixSession: ObservableObject {
    enum Phase: Equatable {
        case idle
        case checking
        case unavailable(QuickFixEdit.Unavailable)
        case suggested(QuickFixChecker.Result)
        case result(QuickFixChecker.Result)
        // Keep the manual check for Back. The second value is nil while the rewrite runs.
        case rewrite(QuickFixChecker.Result, QuickFixRewrite.Result?)
        case applied

        var showsPanel: Bool {
            switch self {
            case .idle, .suggested, .applied: false
            case .checking, .unavailable, .result, .rewrite: true
            }
        }

        var isRewrite: Bool {
            if case .rewrite = self { return true }
            return false
        }

        var correction: String? {
            switch self {
            case let .result(result): result.correction
            case let .rewrite(_, result): result?.text
            default: nil
            }
        }
    }

    @Published private(set) var phase = Phase.idle
    @Published private(set) var offered = false
    var action: QuickFixAction {
        switch phase {
        case .suggested: .review
        case .applied: .undo
        default: .check
        }
    }
    private(set) var edit: QuickFixEdit?
    private let target: KeyboardTextTarget
    private let checker: QuickFixChecker
    private let incognito: () -> Bool
    private let reviewMode: () -> RussianReviewSettings.Mode?
    private var reviewOptions: RussianReviewOptions?
    private var pendingReview: QuickFixChecker.Result?
    private var task: Task<Void, Never>?
    private var applied: String?
    private var writing = false
    weak var engine: FullKeyboardEngine?
    var onChange: (() -> Void)?
    var onEdit: (() -> Void)?

    init(
        target: KeyboardTextTarget, checker: QuickFixChecker = QuickFixChecker(),
        incognito: @escaping () -> Bool = { KeyboardIncognito.isOn() },
        reviewMode: @escaping () -> RussianReviewSettings.Mode? = { RussianReviewSettings().mode }
    ) {
        self.target = target
        self.checker = checker
        self.incognito = incognito
        self.reviewMode = reviewMode
    }

    deinit { task?.cancel() }

    /// Dismiss stale reviews on host callbacks. Apply and Undo also validate synchronously
    /// for apps that move the cursor or change the field without a callback.
    func refresh() {
        guard !writing else { return }
        let available = QuickFixEdit.offered(in: target)
        if offered != available { offered = available }
        // A fast local check can finish before the host echoes insertText.
        // Give the normal UIKit text and selection callbacks one second to
        // confirm the exact insertion. Never poll or move the cursor for it.
        if phase == .idle, reviewOptions != nil {
            guard reviewAllowed, let edit, edit.belongs(to: target) else { return dismiss() }
            if let pendingReview, edit.matches(target) {
                self.pendingReview = nil
                expire()
                transition(to: .suggested(pendingReview))
            }
            return
        }
        if !available || !reviewAllowed || edit?.matches(target, applied: applied) == false {
            dismiss()
        }
    }

    private var reviewAllowed: Bool {
        if phase.isRewrite { return rewriteAllowed }
        guard let reviewOptions else { return true }
        guard let mode = reviewMode(), engine?.needsLiteralText != true else { return false }
        return mode.allows(reviewOptions)
    }

    private var rewriteAllowed: Bool {
        !incognito() && engine?.incognito != true && engine?.needsLiteralText != true
    }

    var canRewrite: Bool {
        guard case .result = phase, reviewOptions == nil, let edit, rewriteAllowed else { return false }
        return QuickFixRewrite.canOffer(edit.text)
    }

    func rewrite() {
        guard case let .result(original) = phase, reviewOptions == nil, let edit else { return }
        guard canRewrite, edit.matches(target) else { return dismiss() }
        transition(to: .rewrite(original, nil))
        task = Task { [weak self, checker, text = edit.text] in
            guard !Task.isCancelled, self?.validateRewrite() == true else { return }
            let result = await checker.rewrite(text)
            guard !Task.isCancelled, let self, self.validateRewrite() else { return }
            self.transition(to: .rewrite(original, result))
        }
    }

    private func validateRewrite() -> Bool {
        guard phase.isRewrite else { return false }
        guard rewriteAllowed, edit?.matches(target) == true else {
            dismiss()
            return false
        }
        return true
    }

    func backToCheck() {
        guard case let .rewrite(original, _) = phase, validateRewrite() else { return }
        task?.cancel()
        task = nil
        transition(to: .result(original))
    }

    /// Stay out of the way while the host commits the dictation. Only surface a
    /// suggestion in the existing strip. A new capture, tap or field cancels it.
    func willInsertDictation(
        _ insertion: String, context: DictationEditTracker.Context, options: RussianReviewOptions?
    ) {
        dismiss()
        guard var options, reviewMode()?.allows(options) == true, engine?.needsLiteralText != true,
              let captured = try? QuickFixEdit(inserting: insertion, into: target, context: context) else { return }
        if !TranscriptFormatter.startsSentence(after: context.before) { options.capitalize = false }
        reviewOptions = options
        edit = captured
        task = Task { [weak self, checker, text = captured.text, options] in
            let suggestion = await checker.reviewDictation(text, options: options)
            guard !Task.isCancelled, let self else { return }
            guard let suggestion else { return self.dismiss() }
            self.pendingReview = suggestion
            self.refresh()
            if self.pendingReview != nil { self.expire(after: .seconds(1)) }
        }
    }

    func tap() {
        if case .suggested(let result) = phase {
            guard reviewAllowed, edit?.matches(target) == true else { return dismiss() }
            task?.cancel()
            task = nil
            transition(to: .result(result))
            return
        }
        if phase == .applied {
            if let applied { write(applied, undo: true) }
            return
        }
        guard phase == .idle, QuickFixEdit.offered(in: target) else { return }
        dismiss()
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
        guard let correction = phase.correction else { return }
        guard reviewAllowed else { return dismiss() }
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
            reviewOptions = nil
            expire()
            transition(to: .applied)
        } else {
            dismiss()
        }
        if wrote { onEdit?() }
    }

    private func expire(after delay: Duration = .seconds(20)) {
        task?.cancel()
        task = Task { [weak self] in
            try? await Task.sleep(for: delay)
            if !Task.isCancelled { self?.dismiss() }
        }
    }

    func dismiss() {
        task?.cancel()
        task = nil
        edit = nil
        applied = nil
        pendingReview = nil
        reviewOptions = nil
        if phase != .idle { transition(to: .idle) }
    }

    private func transition(to next: Phase) {
        phase = next
        onChange?()
    }
}

/// Both the typing strip and the dictation bar use the same labels and actions.
enum QuickFixAction: String {
    case check, review, undo

    var title: String {
        switch self {
        case .check: String(localized: "Quick Fix")
        case .review: String(localized: "Review")
        case .undo: String(localized: "Undo")
        }
    }

    var label: String {
        switch self {
        case .check: title
        case .review: String(localized: "Review dictation")
        case .undo: String(localized: "Undo Quick Fix")
        }
    }

    var hint: String? {
        switch self {
        case .check: String(localized: "Checks selected text or the sentence before the cursor on this device.")
        case .review: String(localized: "Shows suggested changes to the words you just dictated.")
        case .undo: nil
        }
    }

    var symbol: String {
        switch self {
        case .check: "text.badge.checkmark"
        case .review: "checkmark.circle.fill"
        case .undo: "arrow.uturn.backward.circle.fill"
        }
    }

    var identifier: String { "quickFix." + rawValue }
}
