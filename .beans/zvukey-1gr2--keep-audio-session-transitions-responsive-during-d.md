---
# zvukey-1gr2
title: Keep audio session transitions responsive during dictation
status: todo
type: task
priority: normal
created_at: 2026-12-20T15:18:09Z
updated_at: 2026-12-25T16:50:17Z
parent: zvukey-60c7
---

The iOS 27 simulator reports a responsiveness warning in AudioSessionSetupTests.testRecordingLeavesTheHardwareAtItsOwnSampleRate. Earlier phonetic and Russian swipe runs show the same warning. AudioBackend.configureRequestedSession calls setActive synchronously. The test passes and does not measure latency on hardware.

- [ ] Measure activation and deactivation across cold, warm, interrupted and Bluetooth sessions on a real iPhone.
- [x] Review asynchronous activation where available. Preserve the iOS 18 deployment target, serialized recording, background fallback and restoration of other audio.
- [x] Check delayed permission, cancellation, superseded handoffs and interrupted sessions with synthetic test doubles. Re-run the sample-rate test and the full dictation suite.

## Contract and verification

DictationController and its handoff, route, warmup and permission paths request audio from SystemAudioManager. The manager configures AVAudioSession, the recorder and idle tap. The keyboard reads the resulting session and capture state. Keep the bridge, target, generation and permission rules intact. Verify with xcodebuild test -scheme HEXMobile -only-testing:HEXMobileTests/AudioSessionSetupTests -only-testing:HEXMobileTests/DictationControllerTests and the full suite.

## Activation checks

The simulator reported a main-thread hang risk on synchronous activation in the original sample-rate test. With the supported iOS 27 API and the serial transition queue the warning went away. A suspended fake reproduced a separate cancellation bug. A cancelled caller left a late success active. The manager now cancels pending starts, releases a late success before the next start and invalidates stale callbacks. The focused 42-test run passed, including interruption, a newer capture, background refusal, alerts and audio restoration.

## Warm microphone setting

Two more failing tests covered Off during model preparation and a keyboard handoff waiting for permission. A queued warm-up now goes away when Off is chosen in the app or through the shared setting. A fresh explicit recording can still run once. A timed-out handoff leaves the mic off. Both tests now pass. The wider simulator run passed 155 tests including the real sample-rate check and skipped one optional model export reference. No new hang-risk diagnostic appeared.

See ADR 0008. Check actual time to start and stop, interruption recovery, audio restoration and Bluetooth using the phone checklist in ios/docs/build-and-test.md.
