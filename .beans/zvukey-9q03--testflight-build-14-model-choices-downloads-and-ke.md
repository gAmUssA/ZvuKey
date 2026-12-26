---
# zvukey-9q03
title: TestFlight build 14 — Model choices, downloads and key flicks
status: completed
type: milestone
priority: high
created_at: 2026-12-26T03:56:24Z
updated_at: 2026-12-26T04:13:36Z
---

ZvuKey 1.0.0 (14) · Uploaded 25 Dec 2026 · Internal and public beta

Built from `main` at `1d2b849a6d458f26a6f46fedbdad20f05e9c040a` with `ZVUKEY_COMPACT_ULTRA=1` for verification, signing and upload.

- [x] Verify the selected configuration on a fresh simulator with `TEST_RUNNER_ZVUKEY_EXPECT_COMPACT=1`.
- [x] Sign the app and both extensions. Check the IPA and archive symbols.
- [x] Upload the verified IPA once and confirm Apple links it to build 14.
- [x] Read back English and Russian notes and check both groups and the public invitation.

## Verification

- The Compact Ultra package passed its digest check and 13 tests. Fastlane passed 12 tests with 140 assertions.
- On a fresh iPhone 17e simulator with iOS 27.0, the suite passed 1,796 tests with 36 optional skips and no failures. Downloads of GigaAM Dev, Compact Ultra, grammar and punctuation succeeded. The separate Russian pack run passed all 19 tests, including seven with local fixtures. The GigaAM Dev handoff passed with synthetic Russian speech.
- Xcode 27.3 exported a 57,526,963-byte IPA. The app, keyboard and widgets passed signature, profile, entitlement, symbol and privacy checks. The app and keyboard contain Compact Ultra notices and no encoder weights. The prebuilt CTranscribe framework still lacks a matching dSYM.
- [The phone checklist](../ios/docs/testflight.md#upgrade-from-build-13-to-build-14) covers saved preferences, real microphone behavior, key flicks and VoiceOver. These device checks remain open.

## Summary of Changes

ZvuKey 1.0.0 (14) shipped on 25 Dec 2026 (US Eastern time). The build adds a preview of how each model starts dictation, grouped downloads with verification progress, and a bilingual key flick lesson.

App Store Connect linked the single completed upload to the valid iOS build with no errors or warnings. Beta App Review approved it. ZvuKey Internal and ZvuKey Public Beta both showed testing. English and Russian notes matched the [published text](../ios/docs/testflight.md#what-to-test-in-build-14). Automatic notifications were on. The [public invitation](https://testflight.apple.com/join/dpqkwrCE) opened with the existing 1,000-person limit.
