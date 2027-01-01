---
# zvukey-qrur
title: TestFlight build 22 — Symbol shortcuts and Duo Backspace
status: completed
type: milestone
priority: normal
created_at: 2026-12-31T21:15:26Z
updated_at: 2027-01-01T04:47:14Z
---

Build 22 adds an English hint switch and a hands-on symbol lesson (zvukey-cfe4) and fixes Backspace after resizing on iPhone Duo (zvukey-x1sh). See the [tester instructions](../ios/docs/testflight.md#what-to-test-in-build-22). App Store submission stays separate (zvukey-o3yw).

## Delivery

- [x] Verify the build slot, group access, release configuration and the signed app, keyboard and widgets.
- [x] Match the uploaded IPA to the verified export and check Apple’s processing result.
- [x] Read back both What to Test translations, both tester groups, Beta App Review, notifications and the invitation.

## Release source

[PR #55](https://github.com/gAmUssA/ZvuKey/pull/55) merged at `69b68166100fba46fa2a3fca19dc84a7434070c8`. Its tree matches the tested revision `bbbbf1e3a66aa002f9e935feb2aea5a9ee3eb197`. Fastlane built 1.0.0 (22) with the shared project and `ZVUKEY_COMPACT_ULTRA=1`, as in build 21.

## Summary of Changes

- The symbol lesson now previews the character before release. The keyboard resolves pending width changes before handling Backspace. With stale key positions, the regression test produced abcdefmmm after three taps on abcdef. It now produces abc.
- The standard and Compact Ultra simulator suites each passed 1,937 tests with 49 optional skips and no failures. All 44 focused Duo tests and three tests in a separate simulator app passed. Both English replays matched build 21 across 2,000 sentences.
- Fastlane verified the signed app, keyboard and widget profiles, entitlements, symbols and privacy manifests. The icon and optional model notices matched. All 18 new strings shipped in Russian and Simplified Chinese. The archive, IPA, symbols and delivery receipt are retained locally.
- Apple’s file size and checksum matched the 59,930,695-byte export. The completed upload linked to the valid iOS 1.0.0 (22) build with no delivery errors or warnings.
- Apple approved build 22 for TestFlight on 1 January 2027 UTC. Both ZvuKey Internal and ZvuKey Public Beta showed `IN_BETA_TESTING`. English and Russian tester notes matched, automatic notifications were enabled and the [public invitation](https://testflight.apple.com/join/dpqkwrCE) was open with the 1,000-tester limit.
- The 16 unfinished items and the remaining device checks, including physical Duo and spoken VoiceOver testing, carried forward to [build 23](zvukey-4jsr--testflight-build-23-feedback-and-device-checks.md).
