import UIKit
import XCTest
@testable import HEX

final class RecordingWaveformTests: XCTestCase {
    func testSpeechTravelsOutwardAndSilenceReturnsToDots() {
        var envelope = RecordingEnvelope()
        for decibels in [Float.nan, .infinity, -.infinity, -80, -62, -54] {
            envelope.sample(decibels: decibels)
            XCTAssertEqual(envelope.level, 0)
        }
        envelope.sample(decibels: -24)
        let peak = envelope.level
        XCTAssertGreaterThan(peak, 0.7)
        XCTAssertEqual(envelope.amplitude(at: 0), peak)
        XCTAssertEqual(envelope.amplitude(at: 1), 0)
        for distance in 1...RecordingEnvelope.radius {
            envelope.sample(decibels: -62)
            XCTAssertLessThan(envelope.level, peak)
            XCTAssertEqual(envelope.amplitude(at: distance), peak)
        }
        for _ in 0...RecordingEnvelope.radius { envelope.sample(decibels: -62) }
        for distance in 0...RecordingEnvelope.radius { XCTAssertEqual(envelope.amplitude(at: distance), 0) }
        for _ in 0...50 { envelope.sample(decibels: 900) }
        XCTAssertEqual(envelope.level, 1, accuracy: 0.001)
        XCTAssertLessThanOrEqual(envelope.level, 1)
    }

    @MainActor
    func testMeterSamplesOnlyOnScreenWhileRecording() throws {
        let scene = try XCTUnwrap(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let window = UIWindow(windowScene: scene)
        let meter = RecordingWaveformView(loudness: { -28 })
        meter.phase = .recording
        XCTAssertFalse(meter.isSampling)
        window.addSubview(meter)
        XCTAssertEqual(meter.isSampling, !UIAccessibility.isReduceMotionEnabled)
        meter.reduceMotion = true
        XCTAssertFalse(meter.isSampling)
        meter.reduceMotion = false
        meter.isHidden = true
        XCTAssertFalse(meter.isSampling)
        meter.isHidden = false
        for phase in [DotScopePhase.starting, .processing, .failed, .idle, .hidden] {
            meter.phase = phase
            XCTAssertFalse(meter.isSampling)
            XCTAssertEqual(meter.level, 0)
        }
        meter.phase = .recording
        XCTAssertEqual(meter.isSampling, !UIAccessibility.isReduceMotionEnabled)
        meter.removeFromSuperview()
        XCTAssertFalse(meter.isSampling)
    }

    @MainActor
    func testSplitRecordingControlsMirrorAndKeepTheStyleClearOfTheMeter() throws {
        for leading in [false, true] {
            let panel = HexKeyRecordingPanel(loudness: { -42 })
            let metrics = KeyboardMetrics.for(.landscape)
            panel.metrics = metrics
            panel.frame = CGRect(x: 0, y: 0, width: 667, height: metrics.stripArea)
            panel.column = 72...595
            panel.hexOnLeading = leading
            panel.isLandscapeSplit = true
            var doneCount = 0, cancelCount = 0
            panel.onDone = { doneCount += 1 }
            panel.onCancel = { cancelCount += 1 }
            panel.update(phase: .recording, style: .casual)
            panel.layoutIfNeeded()
            let buttons = panel.subviews.compactMap { $0 as? PanelKeyButton }
            let done = try XCTUnwrap(buttons.first { $0.symbol == "checkmark" })
            let cancel = try XCTUnwrap(buttons.first { $0.symbol == "xmark" })
            let style = try XCTUnwrap(panel.subviews.compactMap { $0 as? UILabel }.first)
            XCTAssertEqual(style.text, DictationStyle.casual.label)
            XCTAssertFalse(style.isHidden)
            XCTAssertFalse(style.frame.intersects(panel.wellFrame))
            XCTAssertEqual((leading ? done : cancel).frame.minX, 72, accuracy: 0.01)
            XCTAssertEqual((leading ? cancel : done).frame.maxX, 595, accuracy: 0.01)
            for key in buttons {
                XCTAssertTrue(panel.hitTest(key.center, with: nil) === key)
                XCTAssertGreaterThanOrEqual(key.bounds.width + key.hitOutsets.left + key.hitOutsets.right, 44)
                XCTAssertFalse(key.frame.intersects(panel.wellFrame))
            }
            done.sendActions(for: .touchUpInside)
            cancel.sendActions(for: .touchUpInside)
            XCTAssertEqual(doneCount, 1)
            XCTAssertEqual(cancelCount, 1)
            panel.update(phase: .processing, style: .notes)
            XCTAssertFalse(done.isEnabled)
            XCTAssertTrue(cancel.isEnabled)
            XCTAssertEqual(style.text, DictationStyle.notes.label)
            XCTAssertFalse(panel.scope.isSampling)
            panel.tearDown()
        }
    }
}
