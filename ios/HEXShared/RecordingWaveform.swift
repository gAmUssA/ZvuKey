import SwiftUI
import UIKit

/// The last 0.6 seconds of microphone levels. Both sides read the same history,
/// newest in the middle. A quiet microphone leaves a still row of short dots.
nonisolated struct RecordingEnvelope {
    static let radius = 17
    private var levels = [CGFloat](repeating: 0, count: radius + 1)
    private var head = 0
    private(set) var level: CGFloat = 0

    mutating func sample(decibels: Float) {
        let input = decibels.isFinite ? min(1, max(0, (CGFloat(decibels) + 54) / 30)) : 0
        level += (input - level) * (input > level ? 0.78 : 0.38)
        if level < 0.01 { level = 0 }
        head = (head + 1) % levels.count
        levels[head] = level
    }

    func amplitude(at distance: Int) -> CGFloat {
        levels[(head + levels.count - min(Self.radius, max(0, distance))) % levels.count]
    }
}

/// Pull the non-published dB reading only while visible and recording. This view
/// never opens the microphone, stores audio or triggers SwiftUI updates per frame.
@MainActor
final class RecordingWaveformView: UIView {
    private let loudness: () -> Float
    private let proxy = DisplayLinkProxy()
    private var displayLink: CADisplayLink?
    private var lastFrame: CFTimeInterval = 0
    private var envelope = RecordingEnvelope()
    #if DEBUG
    private let demo = ProcessInfo.processInfo.arguments.contains("--snap-state")
    private var elapsed: Float = 0
    #endif

    var phase: DotScopePhase = .hidden { didSet { if oldValue != phase { refresh() } } }
    var isDark = false { didSet { if isDark != oldValue { setNeedsDisplay() } } }
    var reduceMotion = false { didSet { if reduceMotion != oldValue { refresh() } } }
    var isSampling: Bool { displayLink != nil }
    var level: CGFloat { envelope.level }
    override var isHidden: Bool { didSet { if oldValue != isHidden { refresh() } } }

    init(loudness: @escaping () -> Float) {
        self.loudness = loudness
        super.init(frame: .zero)
        isOpaque = false
        backgroundColor = .clear
        contentMode = .redraw
        isUserInteractionEnabled = false
        isAccessibilityElement = false
        proxy.tickHandler = { [weak self] link in self?.tick(link.timestamp) }
        NotificationCenter.default.addObserver(
            self, selector: #selector(refresh),
            name: UIAccessibility.reduceMotionStatusDidChangeNotification, object: nil
        )
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        refresh()
    }

    @objc private func refresh() {
        guard window != nil, !isHidden, phase == .recording, !reduceMotion,
              !UIAccessibility.isReduceMotionEnabled else {
            tearDown()
            return
        }
        guard displayLink == nil else { return }
        let link = CADisplayLink(target: proxy, selector: #selector(DisplayLinkProxy.tick(_:)))
        link.preferredFrameRateRange = CAFrameRateRange(minimum: 30, maximum: 30, preferred: 30)
        displayLink = link
        link.add(to: .main, forMode: .common)
    }

    func tearDown() {
        displayLink?.invalidate()
        displayLink = nil
        lastFrame = 0
        envelope = RecordingEnvelope()
        setNeedsDisplay()
    }

    private func tick(_ time: CFTimeInterval) {
        let interval = 1.0 / 30
        let delta = lastFrame == 0 ? interval : max(0, time - lastFrame)
        lastFrame = time
        var decibels = loudness()
        #if DEBUG
        if demo {
            elapsed += Float(delta)
            decibels = DotScopeSimulation.demoLoudness(at: elapsed) + 3
        }
        #endif
        // Limit catch-up after an interruption. Never replay a stale peak on resume.
        let count = min(RecordingEnvelope.radius + 1, max(1, Int((delta / interval).rounded())))
        for _ in 0..<count { envelope.sample(decibels: decibels) }
        setNeedsDisplay()
    }

    override func draw(_ rect: CGRect) {
        guard phase != .hidden, let context = UIGraphicsGetCurrentContext(),
              bounds.height > 4, bounds.width > 4 else { return }
        let radius = min(RecordingEnvelope.radius, Int((bounds.width - 4) / 16))
        let pitch = min(10, (bounds.width - 4) / CGFloat(max(1, radius * 2)))
        let rest: CGFloat = 4.5
        let extent = max(0, min(29, bounds.height - 4) - rest)
        let stroke: CGFloat = 2.8
        context.setLineWidth(stroke)
        context.setLineCap(.round)
        context.setStrokeColor((isDark ? UIColor.white : .black).cgColor)
        for index in -radius...radius {
            let distance = abs(index)
            let position = CGFloat(distance) / CGFloat(max(1, radius))
            let taper = 1 - position * position * 0.76
            let height = rest + extent * taper * envelope.amplitude(at: distance)
            let half = (height - stroke) / 2
            let centerX = bounds.midX + CGFloat(index) * pitch
            context.setAlpha((phase == .recording ? 1 : 0.52) * (1 - 0.58 * position * position))
            context.move(to: CGPoint(x: centerX, y: bounds.midY - half))
            context.addLine(to: CGPoint(x: centerX, y: bounds.midY + half))
            context.strokePath()
        }
    }
}

/// Compact dictation bar and full keyboard share the same meter.
struct RecordingWaveform: UIViewRepresentable {
    let phase: DotScopePhase
    let isDark: Bool
    let loudness: () -> Float
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeUIView(context: Context) -> RecordingWaveformView {
        RecordingWaveformView(loudness: loudness)
    }

    func updateUIView(_ view: RecordingWaveformView, context: Context) {
        view.isDark = isDark
        view.reduceMotion = reduceMotion
        view.phase = phase
    }

    static func dismantleUIView(_ view: RecordingWaveformView, coordinator: ()) {
        view.tearDown()
    }
}
