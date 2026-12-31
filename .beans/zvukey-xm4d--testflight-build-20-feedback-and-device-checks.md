---
# zvukey-xm4d
title: TestFlight build 20 — Repeat GigaAM Dev dictation
status: completed
type: milestone
priority: normal
created_at: 2026-12-31T04:31:22Z
updated_at: 2026-12-31T18:00:37Z
---

Build 20 reuses verification for an unchanged GigaAM Dev keyboard copy. The app and keyboard still verify new copies. The decoder unloads after every turn. Successful in-keyboard reports can show verification, model loading and recognition times with the existing diagnostics opt-in.

- [x] Confirm the tested main commit, app identity, two existing tester groups and unused build number.
- [x] Verify signing, profiles, App Group, symbols, icon, translations, notices and privacy for the archive and exported IPA.
- [x] Upload the signed IPA once and compare Apple’s file size and checksum with the local export.
- [x] Match Apple’s completed upload to the valid ZvuKey 1.0.0 (20) build.
- [x] Read back English and Russian What to Test and assign the build to both groups.
- [x] Verify Beta App Review approval, Testing in both groups, automatic notifications and the public invitation.

## Release source

[PR #50](https://github.com/gAmUssA/ZvuKey/pull/50) merged into main at `3a9c3b339ac028b8e9d6bc03c85dbe0744e64eae`. Its tree matches the tested commit `9cad4fed6f6a95dc0f975112d26cd6b2790ae626`. Fastlane used the shared identity, version 1.0.0, build 20 and `ZVUKEY_COMPACT_ULTRA=1`. Both the standard and Compact Ultra configurations passed unsigned archive checks.

See the [phone comparison](../ios/docs/testflight.md#compare-gigaam-dev-recordings-in-build-20) and the [tester instructions](../ios/docs/testflight.md#what-to-test-in-build-20).

The [next milestone](zvukey-qyc1--testflight-build-21-feedback-and-device-checks.md) carries the outstanding hardware checks, including GigaAM Dev on older phones (zvukey-1un4).

## Summary of Changes

- Apple approved ZvuKey 1.0.0 (20) for beta testing on 2026-12-31 UTC. App Store Connect listed build 20 in both ZvuKey Internal and ZvuKey Public Beta and showed both as `IN_BETA_TESTING`. Automatic notifications were on. The [public invitation](https://testflight.apple.com/join/dpqkwrCE) opened with the existing limit of 1,000 testers.
- Both translations of [What to Test](../ios/docs/testflight.md#what-to-test-in-build-20) matched the text Apple returned. The signed archive and IPA passed signature, profile, App Group, privacy and symbol checks. Both the app and keyboard contained all six translated diagnostics labels. Apple’s file checksum and completed upload matched the signed export. The archive, crash symbols, signed IPA and receipt were retained locally.
- Both the standard and Compact Ultra simulator suites passed 1,910 tests, with 42 conditional skips and no failures each. All 117 focused cases ran, including the 13 new tests. The existing FluidAudio warnings remain tracked in zvukey-l4ip.
- Two completed items stay under build 20. The 17 open items moved to the draft build 21 milestone with their priorities and descriptions unchanged. Physical iPhone performance, memory, restarts and heat still need testing in [zvukey-1un4](zvukey-1un4--measure-rumble-and-gigaam-dev-on-a-lower-memory-ip.md).
