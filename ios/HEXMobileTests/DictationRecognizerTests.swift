import Foundation
@testable import HEX
import Testing
import UIKit

struct DictationRecognizerTests {
    @MainActor @Test func onlyTheLastDeliveredSourceIsVisibleUntilTheNextCapture() throws {
        let model = KeyboardViewModel()
        func apply(_ state: KeyboardDictationState, access: Bool = true) {
            model.applyBridgeState(
                hasFullAccess: access, snapshot: KeyboardSnapshot(state: state, heartbeat: 1, expiresAt: 9),
                isModelInstalled: true, style: .polished, now: 2, animated: false
            )
        }
        let local = DictationSource(recognizer: .parakeetV2)
        let fallback = DictationSource(status: .offline, recognizer: .appleSpeech)
        apply(.ready)
        model.showDictationSource(local)
        #expect(model.statusSlot == .route(local))
        model.showDictationSource(fallback)
        apply(.ready)
        #expect(model.statusSlot == .route(fallback))
        let spoken = try #require(fallback.label)
        #expect(spoken.contains("Apple Speech"))
        #expect(spoken.contains(AstraStatus.offline.label))
        let cloud = DictationSource(status: .astra, recognizer: .parakeetV2)
        #expect(cloud.recognizer == nil)
        #expect(cloud.label == String(localized: "Transcribed by the relay"))
        model.showDictationSource(DictationSource())
        #expect(model.resultSource.isEmpty)
        for state in [KeyboardDictationState.starting, .recording, .transcribing] {
            model.showDictationSource(local)
            apply(state)
            #expect(model.resultSource.isEmpty)
        }
        model.showDictationSource(local)
        apply(.ready, access: false)
        #expect(model.resultSource.isEmpty)
        #expect(model.statusSlot == .noAccess)
    }

    @MainActor @Test(arguments: [false, true])
    func modelNameDoesNotTakeOverUndoOrReview(_ leading: Bool) throws {
        let strip = KeyboardStripView(frame: CGRect(x: 0, y: 0, width: 264, height: 44))
        strip.hexOnLeading = leading
        let buttons = strip.subviews.compactMap { $0 as? UIButton }
        let badge = try #require(buttons.compactMap { $0 as? AstraBadgeButton }.first)
        let undo = try #require(buttons.first { $0.configuration?.title == String(localized: "Undo dictation") })
        for recognizer in DictationRecognizer.allCases {
            let source = DictationSource(recognizer: recognizer)
            strip.update(suggestions: [], showsUndo: true, statusText: nil, resultSource: source, quickFix: .review)
            strip.layoutIfNeeded()
            let review = try #require(buttons.first { $0.accessibilityIdentifier == QuickFixAction.review.identifier })
            #expect(!review.isHidden && !badge.isHidden && !undo.isHidden)
            #expect(review.configuration?.attributedTitle != nil)
            #expect(badge.currentTitle == recognizer.name)
            #expect(badge.menu?.title == source.label)
            #expect(badge.accessibilityLabel == source.label)
            #expect(badge.bounds.width >= 44 && undo.bounds.width >= 44)
            #expect(undo.configuration?.image == nil)
            #expect(undo.titleLabel?.numberOfLines == 1)
            #expect(undo.accessibilityLabel == String(localized: "Undo dictation"))
            #expect(undo.frame.minX - badge.frame.maxX >= 3)
            #expect(strip.hitTest(badge.center, with: nil) === badge)
            #expect(strip.hitTest(undo.center, with: nil) === undo)
            #expect(!badge.frame.intersects(review.frame))
            #expect(!review.frame.intersects(undo.frame))
        }
        let offline = DictationSource(status: .offline, recognizer: .appleSpeech)
        strip.update(suggestions: [], showsUndo: true, statusText: nil, resultSource: offline)
        strip.layoutIfNeeded()
        #expect(badge.currentImage != nil && badge.currentTitle == "Apple Speech")
        #expect(badge.menu?.title == offline.label)
        strip.update(suggestions: [], showsUndo: true, statusText: nil)
        strip.layoutIfNeeded()
        #expect(undo.configuration?.image != nil)
        #expect(undo.configuration?.title == String(localized: "Undo dictation"))
        #expect(badge.isHidden && !undo.isHidden)
        #expect(badge.currentTitle == nil && badge.menu == nil)
    }

    @Test func heldTextKeepsTheCorrectRecognizerAndDeliveryWindow() throws {
        let id = UUID()
        var held = KeyboardHeldDictation(id: "1", text: "Hi", heard: nil, document: id, finishedAt: 1)
        let old = try JSONDecoder().decode(KeyboardHeldDictation.self, from: JSONEncoder().encode(held))
        #expect(old.recognizer == nil)
        held.recognizerID = DictationRecognizer.parakeetV2.rawValue
        let decoded = try JSONDecoder().decode(KeyboardHeldDictation.self, from: JSONEncoder().encode(held))
        #expect(decoded.recognizer == .parakeetV2)
        #expect(decoded.result.source.recognizer == .parakeetV2)
        #expect(decoded.result.transcript == held.text)
        #expect(decoded.delivery(in: id, at: 5) == .insert)
        #expect(decoded.delivery(in: UUID(), at: 5) == .offer)
        #expect(decoded.delivery(in: id, at: 1000) == .expired)
        held.recognizerID = "future"
        #expect(held.recognizer == nil)
    }

    @Test func heldResultsKeepTheRelayOutcomeButNeverApplyItToAnotherEngine() throws {
        var held = KeyboardHeldDictation(
            id: "late", text: "Hello", heard: nil, document: nil, finishedAt: 1,
            recognizerID: DictationRecognizer.appleSpeech.rawValue,
            astraStatusID: AstraStatus.timedOut.rawValue, relayName: "Old provider"
        )
        let decoded = try JSONDecoder().decode(KeyboardHeldDictation.self, from: JSONEncoder().encode(held))
        #expect(decoded.result.source == DictationSource(status: .timedOut, recognizer: .appleSpeech))
        held.astraStatusID = "future"
        #expect(held.result.source == DictationSource(recognizer: .appleSpeech))
        held.astraStatusID = AstraStatus.astra.rawValue
        #expect(held.result.source == DictationSource(status: .astra, relayName: "Old provider"))
        held.relayName = "Invalid\nlabel"
        #expect(held.result.source == DictationSource(status: .astra))
    }

    @MainActor @Test func completedRelayUsesTheOriginalNameAfterHandoffOrPaste() throws {
        let name = "Example provider"
        let source = DictationSource(status: .astra, relayName: name)
        let payload = KeyboardResult(id: "completed", transcript: "Hi", source: source)
        let phase = KeyboardLocalCapturePhase.finished(jobID: "job", result: payload)
        let snapshot = try #require(phase.snapshot(now: 2, loudnessDB: -50))
        let data = try JSONEncoder().encode(snapshot)
        let received = try JSONDecoder().decode(KeyboardSnapshot.self, from: data)
        #expect(received.resultRelayName == name)
        #expect(received.resultRecognizer == nil)
        for pasting in [true, false] {
            let result = try #require(KeyboardResult(snapshot: received, pasting: pasting))
            #expect(result.source == source)
            #expect(result.source.label == String(localized: "Transcribed by \(name)"))
        }
        let stale = KeyboardSnapshot(
            state: .recording, heartbeat: 2, expiresAt: 8, jobID: "next", resultID: "done",
            transcript: "Hi", message: "Old", messageAt: 1, resultAstraStatus: .astra, resultRelayName: name
        )
        let dropped = stale.droppingStaleMessage(at: 1000).droppingOrphanedJob(at: 1000)
        #expect(dropped.resultRelayName == name)
    }

    @Test func localRecognitionPreservesTheActualModelAndReview() throws {
        let options = RussianReviewOptions(
            capitalize: true, endsWithPeriod: false, developerTerms: true, mayReplacePeriod: false
        )
        let engines: [DictationEngine] = [
            .appleSpeech, .onDeviceRecognizer, .parakeetV2, .parakeetUltra, .cohereNano,
            .gigaAM(.multilingual), .gigaAM(.developer)
        ]
        #expect(DictationEngine.undecided.recognizer == nil)
        let appModels = try engines.map { engine in
            let recognizer = try #require(engine.recognizer)
            return (recognizer, engine.displayName)
        }
        let models = appModels + [
            (DictationRecognizer.compactUltra, "Compact Ultra"), (.tinyASRLite, "TinyASR Lite"),
            (.rumble2Flash, "Rumble 2 Flash")
        ]
        #expect(Set(models.map(\.0)) == Set(DictationRecognizer.allCases))
        for (recognizer, displayName) in models {
            let result = KeyboardResult(
                id: "1", transcript: "Привет", source: DictationSource(recognizer: recognizer), russianReview: options
            )
            let phase = KeyboardLocalCapturePhase.finished(jobID: "job", result: result)
            let snapshot = try #require(phase.snapshot(now: 2, loudnessDB: -50))
            let data = try JSONEncoder().encode(snapshot)
            let received = try JSONDecoder().decode(KeyboardSnapshot.self, from: data)
            #expect(received.resultRecognizer?.name == displayName)
            #expect(received.resultAstraStatus == nil)
            #expect(received.russianReview == options)
            #expect(received == snapshot)
            let insertion = try #require(KeyboardResult(snapshot: received, pasting: false))
            #expect(insertion.source.recognizer == recognizer)
            #expect(insertion.russianReview == options)
            let paste = try #require(KeyboardResult(snapshot: received, pasting: true))
            #expect(paste.source == insertion.source)
            #expect(paste.russianReview == nil)
        }
    }

    @Test func incompleteSnapshotsHaveNoResultForEitherInsertionPath() {
        let missingID = KeyboardSnapshot(state: .ready, heartbeat: 1, expiresAt: 2, transcript: "Hi")
        let missingText = KeyboardSnapshot(state: .ready, heartbeat: 1, expiresAt: 2, resultID: "a")
        for snapshot in [.offline, missingID, missingText] {
            #expect(KeyboardResult(snapshot: snapshot, pasting: false) == nil)
            #expect(KeyboardResult(snapshot: snapshot, pasting: true) == nil)
        }
    }

    @Test func manualPasteKeepsAttributionWithoutReplayingMetadata() throws {
        let failure = TranslationFailure(
            .notDownloaded, source: Locale.Language(identifier: "ru"), target: Locale.Language(identifier: "en")
        )
        let snapshot = KeyboardSnapshot(
            state: .ready, heartbeat: 2, expiresAt: 8, resultID: "1", resultExpiresAt: 7,
            transcript: "Привет", heard: "привет", stages: DictationStages(recordedMS: 100),
            translationFailure: failure, resultAstraStatus: .offline, resultRecognizer: .appleSpeech,
            russianReview: RussianReviewOptions(
                capitalize: true, endsWithPeriod: false, developerTerms: true, mayReplacePeriod: false
            )
        )
        let automatic = try #require(KeyboardResult(snapshot: snapshot, pasting: false))
        #expect(automatic.russianReview == nil)
        #expect(automatic.stages?.recordedMS == 100)
        #expect(automatic.translationFailure == failure)
        let paste = try #require(KeyboardResult(snapshot: snapshot, pasting: true))
        #expect(paste.source == DictationSource(status: .offline, recognizer: .appleSpeech))
        #expect(paste.expiresAt == 7)
        #expect(paste.heard == "привет")
        #expect(paste.stages == nil)
        #expect(paste.translationFailure == nil)
        #expect(paste.russianReview == nil)
    }

    @Test func resultIdentitySurvivesExpiryOfOtherSnapshotFields() {
        let snapshot = KeyboardSnapshot(
            state: .recording, heartbeat: 2, expiresAt: 8, jobID: "next", resultID: "done",
            transcript: "Hello", message: "Old", messageAt: 1, activeAstraStatus: .streaming,
            resultAstraStatus: .offline, resultRecognizer: .appleSpeech
        )
        let dropped = snapshot.droppingStaleMessage(at: 1000).droppingOrphanedJob(at: 1000)
        #expect(dropped.state == .offline)
        #expect(dropped.message == nil)
        #expect(dropped.resultRecognizer == .appleSpeech)
        #expect(dropped.resultAstraStatus == .offline)
    }

    @Test func olderAndUnknownResultsStillDeliverText() throws {
        let snapshot = KeyboardSnapshot(state: .ready, heartbeat: 1, expiresAt: 10, resultID: "1", transcript: "Hi")
        let encoded = try JSONEncoder().encode(snapshot)
        var fields = try #require(JSONSerialization.jsonObject(with: encoded) as? [String: Any])
        #expect(fields["resultRecognizer"] == nil)
        #expect(fields["resultRelayName"] == nil)
        #expect(try JSONDecoder().decode(KeyboardSnapshot.self, from: encoded) == snapshot)
        fields["resultRecognizer"] = "unsupported model"
        let future = try JSONSerialization.data(withJSONObject: fields)
        let decoded = try JSONDecoder().decode(KeyboardSnapshot.self, from: future)
        #expect(decoded.resultRecognizer == nil)
        #expect(decoded.transcript == "Hi")
    }
}
