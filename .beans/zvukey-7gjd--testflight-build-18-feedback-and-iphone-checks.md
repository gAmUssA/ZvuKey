---
# zvukey-7gjd
title: TestFlight build 18 — TinyASR Lite and keyboard controls
status: completed
type: milestone
priority: normal
created_at: 2026-12-28T23:06:43Z
updated_at: 2026-12-30T08:36:38Z
---

Build 18 adds opt-in TinyASR Lite and language switching, Done during local microphone startup and an optional Delete slider. It also improves the compact bar for VoiceOver and checks the compiled keyboard before upload. The [English and Russian guide](../ios/docs/testflight.md#what-to-test-in-build-18) lists the phone checks. A first App Store submission remains separate (zvukey-o3yw).

- [x] Check the candidate on main against the verified app tree. Confirm the Apple app, build number, both existing groups and the public invitation limit.
- [x] Check the shared signing profiles and prepare both translations from the test plan.
- [x] Verify the release simulator suite, signed archive, exported IPA, extensions and symbols.
- [x] Match the completed Apple upload to the IPA and verify that the exact build processed successfully.
- [x] Read back both translations and confirm availability in both groups, notifications and the public invitation.

## Release source

[PR #43](https://github.com/gAmUssA/ZvuKey/pull/43) introduced TinyASR Lite. [PR #44](https://github.com/gAmUssA/ZvuKey/pull/44) merged the keyboard changes into main at `4e046493628b46b2401fc6726f25c915f56a4c77`. The release used the shared app identity, version 1.0.0 and `ZVUKEY_COMPACT_ULTRA=1` to retain the optional trial from build 17.

The [next milestone](zvukey-5s4n--testflight-build-19-feedback-and-device-checks.md) carries the open iPhone upgrade, VoiceOver and dictation checks. Live autocorrect remains deferred in zvukey-yw7e.

## Summary of Changes

On December 30, 2026, Apple approved 1.0.0 (18) for TestFlight. App Store Connect listed the build as `IN_BETA_TESTING` in both ZvuKey Internal and ZvuKey Public Beta. Automatic notifications were enabled. English and Russian What to Test matched the guide. The [public invitation](https://testflight.apple.com/join/dpqkwrCE) opened with the existing 1,000-person limit.

- Fastlane verification on an iPhone 17 simulator running iOS 27.0 passed 1,883 tests with 32 conditional skips and no failures. Separate runs on the identical source tree covered 25 of those skips, for 1,908 distinct passes. Seven optional checks still need speech, language model or replay fixtures.
- Verified the app, keyboard and widget signatures, profiles, privacy checks and crash symbols. Apple matched the IPA size and checksum, reported no delivery errors or warnings and linked the upload to the valid build. Retained the archive, IPA, symbols, test results and notes locally.
- Kept six completed items with build 18. Moved 14 open items to the build 19 draft and added the Simplified Chinese follow-up (zvukey-z2z2). Testing on a physical iPhone, including spoken VoiceOver and older-device timing, remains open.
