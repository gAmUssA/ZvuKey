---
# zvukey-1gr2
title: Keep audio session transitions responsive during dictation
status: todo
type: task
priority: normal
created_at: 2026-12-20T15:18:09Z
updated_at: 2026-12-20T15:18:09Z
---

The iOS 27 simulator reports a responsiveness warning in AudioSessionSetupTests.testRecordingLeavesTheHardwareAtItsOwnSampleRate. Earlier phonetic and Russian swipe runs show the same warning. AudioBackend.configureRequestedSession calls setActive synchronously. The test passes and does not measure latency on hardware.

- [ ] Measure activation and deactivation across cold, warm, interrupted and Bluetooth sessions on a real iPhone.
- [ ] Review asynchronous activation where available. Preserve the iOS 18 deployment target, serialized recording, background fallback and restoration of other audio.
- [ ] Check delayed permission, cancellation, superseded handoffs and interrupted sessions with synthetic test doubles. Re-run the sample-rate test and the full dictation suite.
