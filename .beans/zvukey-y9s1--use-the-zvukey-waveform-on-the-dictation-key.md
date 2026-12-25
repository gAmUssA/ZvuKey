---
# zvukey-y9s1
title: Use the ZvuKey waveform on the dictation key
status: completed
type: feature
priority: normal
created_at: 2026-12-20T01:41:16Z
updated_at: 2026-12-25T16:49:47Z
parent: zvukey-wefc
---

Use the current app artwork in the keyboard for the mic session off and ready states. Preserve the recording meter, stop, cancel, Full Access and press-and-hold behavior.

- [x] Trace the keyboard, compact bar and related preview artwork.
- [x] Implement a shared mark with a visible shape difference and accessible names.
- [x] Verify off, warm, recording and return states with simulator rendering, gestures, appearance checks and tests.

## Updated artwork

The owner chose a bare waveform with no surrounding border for the off state. Retain the filled red tile and white bars while the session is active. Repeat the visual and automated checks for the revised drawing.

## Summary of Changes

Both keyboard surfaces and the app use the five bars from the ZvuKey icon. The off state has no tile or outline. A red tile with white bars and a VoiceOver value indicate an active session. The recording meter and gestures keep their existing behavior. Setup identifies the bars and shows download progress inside them. A new Debug scene reproduces the GigaAM prompt.

A regression test reproduced the stale active mark when a session expired during transcription. Both keyboard views now redraw at expiry without refreshing on every tick.

Inspected 23 simulated scenes and 17 additional layout images. The iPhone suite passed 1,473 tests with 21 optional skips and no failures, including both local speech models and Dev alone. The two optional keyboard rendering tests also passed separately. The unsigned Fastlane archive for 1.0.0 (2) passed branding, privacy, identifier, icon and dSYM checks. Build 1 stays on TestFlight. Real microphone and VoiceOver use on a physical phone remain unverified.
