---
# zvukey-4jsr
title: TestFlight build 23 — Feedback and device checks
status: completed
type: milestone
priority: normal
created_at: 2027-01-01T04:39:41Z
updated_at: 2027-01-02T01:45:47Z
---

Build 23 adds cellular download choices (zvukey-ypgx) and a local dictation test with Home Stats (zvukey-depe). See the [tester instructions](../ios/docs/testflight.md#what-to-test-in-build-23). App Store submission stays separate (zvukey-o3yw).

## Delivery

- [x] Check the build slot, existing groups and notification settings.
- [x] Verify the release source and sign the app, keyboard and widgets with Compact Ultra enabled.
- [x] Match Apple’s upload and processed build to the verified local IPA.
- [x] Check both What to Test translations, Beta App Review, both TestFlight groups and the public invitation.

## Release source

[PR #57](https://github.com/gAmUssA/ZvuKey/pull/57) and [PR #58](https://github.com/gAmUssA/ZvuKey/pull/58) are included. Fastlane built 1.0.0 (23) from `7a72bfe25c83fec69af59ede1059afcff9bb80da` on `main` with the shared signing project and `ZVUKEY_COMPACT_ULTRA=1`. Its source tree matches the tested revision `bb24db41c7f2ff763d5b6a3ed032b6a9e68b112d`.

## Summary of Changes

- Test dictation shows recording length, the delay after Stop, the app model and the text before and after formatting. Only the open test can replay the clip. Home Stats has no replay. System commands stopping a test return no text.
- GigaAM, TinyASR Lite, Rumble and Compact Ultra offer one-time and saved cellular choices. Automatic Parakeet downloads have a separate per-model button on Home and in Dictation.
- The signed project’s simulator run passed 1,975 tests, including all 19 feature tests. There were 39 optional skips and no failures. All 96 keyboard screenshots and 650 typing cases matched the release candidate.
- Fastlane and the payload checks verified the signatures, entitlements, profiles, symbols, privacy manifests, icon and notices. All 44 new strings shipped in Russian and Simplified Chinese. The archive, IPA, symbols and upload receipt are retained locally.
- Apple matched the 60,093,222-byte IPA and checksum to build 23. Processing completed, both English and Russian notes matched and Beta App Review approved the build. Both ZvuKey Internal and ZvuKey Public Beta show Testing with notifications enabled. The [public invitation](https://testflight.apple.com/join/dpqkwrCE) remains open with a limit of 1,000 testers.

The 16 ongoing tasks and outstanding checks on physical iPhones moved to [build 24](./zvukey-4gyr--testflight-build-24-feedback-and-device-checks.md).
