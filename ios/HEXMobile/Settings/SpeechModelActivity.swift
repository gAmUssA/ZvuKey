import SwiftUI

/// What the app's speech models are doing, as Settings explains it. Another model can be picked
/// while one gets ready, but not while a recording or a copy still depends on it.
enum SpeechModelActivity: Equatable {
    case ready(String)
    case needed
    /// `model` is nil until ZvuKey has picked the standard engine; `fraction` until it says.
    case preparing(model: String?, step: String, fraction: Double?)
    case permission
    case recording
    case transcribing
    case verifyingCopy
    case failed(String)

    static func resolve(
        phase: DictationController.Phase,
        active: String,
        modelFailed: Bool,
        preparing: String?,
        progress: ModelPreparationProgress,
        verifyingCopy: Bool = false
    ) -> SpeechModelActivity {
        switch phase {
        case .requestingPermission: return .permission
        case .recording: return .recording
        case .transcribing: return .transcribing
        case .modelRequired, .preparingModel, .ready, .failed: break
        }
        if verifyingCopy { return .verifyingCopy }
        switch phase {
        case .preparingModel:
            return .preparing(
                model: preparing,
                step: progress.detail,
                fraction: progress.fractionCompleted > 0 ? min(1, progress.fractionCompleted) : nil
            )
        // A microphone or transcription failure leaves the model ready.
        case let .failed(message) where modelFailed: return .failed(message)
        case .modelRequired: return .needed
        default: return .ready(active)
        }
    }

    /// The controller cancels a load that another choice replaces, so picking is safe then.
    var allowsSelection: Bool {
        switch self {
        case .ready, .needed, .preparing, .failed: true
        case .permission, .recording, .transcribing, .verifyingCopy: false
        }
    }

    /// Removing files waits for a load too: it may still read them.
    var allowsRemoval: Bool {
        if case .preparing = self { return false }
        return allowsSelection
    }

    var isWorking: Bool {
        switch self {
        case .ready, .needed, .failed: false
        case .preparing, .permission, .recording, .transcribing, .verifyingCopy: true
        }
    }

    var title: String {
        switch self {
        case let .ready(model): model
        case .needed: String(localized: "No speech model is ready")
        case let .preparing(model?, _, _): String(localized: "Preparing \(model)")
        case .preparing(nil, _, _): String(localized: "Preparing the standard speech model")
        case .permission: String(localized: "Waiting for microphone access")
        case .recording: String(localized: "Recording in progress")
        case .transcribing: String(localized: "Transcribing your recording")
        case .verifyingCopy: String(localized: "Verifying the keyboard’s copy of GigaAM Dev")
        case .failed: String(localized: "The speech model didn’t load")
        }
    }

    var detail: String {
        switch self {
        case .ready: String(localized: "Ready to dictate in the app")
        case .needed: String(localized: "Tap Set up to get it ready.")
        case .preparing: String(localized: "You can choose another installed model while this one gets ready.")
        case .permission: String(localized: "Answer the microphone request to change models.")
        case .recording: String(localized: "Finish or cancel the recording to change models.")
        case .transcribing, .verifyingCopy: String(localized: "You can change models when this finishes.")
        case let .failed(message): message
        }
    }

    /// Read aloud when it changes. Progress stays out, so a download doesn't talk over itself.
    var announcement: String {
        switch self {
        case let .ready(model): String(localized: "\(model) is ready")
        case let .failed(message): message
        default: title
        }
    }
}

extension DictationController {
    /// The model getting ready now, nil while the standard engine is still being picked.
    var preparingModelName: String? {
        if let preparingEngine { return preparingEngine.displayName }
        return englishOnly ? nil : languageSettings.gigaAMChoice()?.model.name
    }

    func speechModelActivity(verifyingCopy: Bool = false) -> SpeechModelActivity {
        var modelFailed = false
        if case .failed = modelState { modelFailed = true }
        return .resolve(
            phase: phase,
            active: engineName,
            modelFailed: modelFailed,
            preparing: preparingModelName,
            progress: modelPreparation,
            verifyingCopy: verifyingCopy
        )
    }
}

/// The model in use or getting ready, and why the choices below it may have to wait.
struct SpeechModelStatusCard<Rows: View>: View {
    let activity: SpeechModelActivity
    let prepare: () -> Void
    @ViewBuilder var rows: Rows

    private var prepareLabel: LocalizedStringKey? {
        switch activity {
        case .needed: "Set up"
        case .failed: "Try again"
        default: nil
        }
    }

    var body: some View {
        SettingsCard {
            VStack(alignment: .leading, spacing: 10) {
                HStack(alignment: .top, spacing: 12) {
                    mark.frame(minWidth: 22, minHeight: 22)
                    SettingsRowLabel(title: activity.title, detail: activity.detail)
                }
                if case let .preparing(_, step, fraction) = activity {
                    VStack(alignment: .leading, spacing: 8) {
                        if let fraction {
                            ProgressView(value: fraction).tint(HexTheme.textBase)
                        }
                        Text(step)
                            .font(.footnote)
                            .foregroundStyle(HexTheme.textMuted)
                    }
                    .padding(.leading, 34)
                }
            }
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("speech-model-activity")
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .frame(maxWidth: .infinity, alignment: .leading)
            if let prepareLabel {
                SettingsDivider()
                Button(action: prepare) {
                    Text(prepareLabel)
                        .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                        .contentShape(Rectangle())
                }
                .padding(.horizontal, 16)
            }
            rows
        }
        .onChange(of: activity.announcement) { _, text in
            AccessibilityNotification.Announcement(text).post()
        }
    }

    @ViewBuilder
    private var mark: some View {
        if activity.isWorking {
            ProgressView()
        } else {
            switch activity {
            case .ready:
                Image(systemName: "checkmark.circle.fill").foregroundStyle(HexTheme.success)
            default:
                Image(systemName: "exclamationmark.circle").foregroundStyle(HexTheme.textMuted)
            }
        }
    }
}

extension SpeechModelStatusCard where Rows == EmptyView {
    init(activity: SpeechModelActivity, prepare: @escaping () -> Void) {
        self.init(activity: activity, prepare: prepare) { EmptyView() }
    }
}
