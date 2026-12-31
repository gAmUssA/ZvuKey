---
# zvukey-qyc1
title: TestFlight build 21 — Model download progress
status: completed
type: milestone
priority: normal
created_at: 2026-12-31T17:54:24Z
updated_at: 2026-12-31T21:18:09Z
---

Build 21 fixes the download indicator reported in zvukey-r5r2. See the [tester instructions](../ios/docs/testflight.md#what-to-test-in-build-21). Keep App Store submission separate (zvukey-o3yw).

- [x] Confirm the tested main commit, signed app and extension IDs, profiles, privacy, icon, symbols and correct build number.
- [x] Verify the signed file and completed upload with Apple, then confirm the valid build.
- [x] Verify English and Russian notes, both tester groups, review, automatic notifications and the public link.

## Release source

[PR #53](https://github.com/gAmUssA/ZvuKey/pull/53) merged at `d07e6fb9e36da47721408864b6418ea8566b27d4`. Its tree matches the tested revision `05d33f78ad254c7102fdb7c8f6b8454928a9cf1c`. Fastlane used version 1.0.0, build 21, the shared signing configuration and `ZVUKEY_COMPACT_ULTRA=1`. The app, keyboard and widget passed profile, signature, symbol and privacy checks. The icon and optional model notices matched, and both Russian and Simplified Chinese translations shipped for the nine updated keys.

## Summary of Changes

- ZvuKey now shows actual model transfer progress and verification. The build 20 report and reproduction are in zvukey-r5r2. Implementation and simulator checks are in zvukey-5osr.
- Both unsigned Release archives passed. The standard simulator run passed 1,912 tests with 52 conditional skips. The Compact Ultra configuration passed 1,916 with 48 conditional skips. Both finished without failures. Extra tests covered live Dev, TinyASR Lite and Compact Ultra downloads and installation of the pinned Rumble archive. Live Russian grammar and punctuation downloads passed in both runs.
- Apple validated the 59,911,718-byte IPA. Its file size and checksum matched the export. The completed upload linked to 1.0.0 (21) with zero delivery errors and warnings. The signed archive, IPA, symbols and receipt are retained locally.
- Apple approved build 21 for beta testing on 2026-12-31 UTC. Both ZvuKey Internal and ZvuKey Public Beta showed `IN_BETA_TESTING`. The English and Russian notes matched, automatic notifications were enabled, and the [public invitation](https://testflight.apple.com/join/dpqkwrCE) opened with the 1,000-tester limit unchanged.
- The 16 unfinished tasks moved to the [draft build 22 milestone](zvukey-qrur--testflight-build-22-feedback-and-device-checks.md). Physical network transitions and spoken VoiceOver remain phone checks. App Store submission stays separate.
