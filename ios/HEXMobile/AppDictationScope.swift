import SwiftUI

/// Keep the existing animation mounted for idle and processing. During
/// capture only the meter shared with the keyboard samples microphone levels.
struct AppDictationScope: View {
    let dictation: DictationController
    let phase: DotScopePhase
    let leading: Float
    let trailing: Float
    let fade: Float

    var body: some View {
        let recording = phase == .recording
        let loudness = { [weak dictation] in dictation?.loudnessDB ?? -120 }
        return ZStack {
            DotScopeView(
                phase: recording ? .hidden : phase,
                tuning: .bar(leadingInset: leading, trailingInset: trailing, fade: fade),
                drawPlate: false
            )
            .opacity(recording || phase == .hidden ? 0 : 1)
            if recording {
                RecordingWaveform(phase: phase, isDark: true, loudness: loudness)
                    .padding(.leading, CGFloat(leading))
                    .padding(.trailing, CGFloat(trailing))
            }
        }
        .clipShape(Capsule())
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}
