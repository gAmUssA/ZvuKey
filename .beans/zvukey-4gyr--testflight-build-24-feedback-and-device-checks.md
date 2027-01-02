---
# zvukey-4gyr
title: TestFlight build 24 — Feedback and device checks
status: completed
type: milestone
priority: normal
created_at: 2027-01-02T01:35:29Z
updated_at: 2027-01-02T14:58:47Z
---

Build 24 brings speech models, downloads and storage together in Dictation (zvukey-po7o). See the [tester instructions](../ios/docs/testflight.md#what-to-test-in-build-24). App Store submission stays separate (zvukey-o3yw).

## Delivery

- [x] Check the build slot, existing groups and notification settings.
- [x] Verify the release source and sign the app, keyboard and widgets with Compact Ultra enabled.
- [x] Match Apple’s upload and processed build to the verified local IPA.
- [x] Check both What to Test translations, Beta App Review, both TestFlight groups and the public invitation.

## Release source

Fastlane built 1.0.0 (24) from `d23f4ecfb24ce3e2958782fe7cf93de106fa205e` on `main` with the shared signing project and `ZVUKEY_COMPACT_ULTRA=1`. [PR #60](https://github.com/gAmUssA/ZvuKey/pull/60) contains the Dictation changes. The source tree matches the tested revision `17653cca8821e4b4e6ba7dc3b40408a82ac85d63`.

## Summary of Changes

- Dictation now shows what the app and keyboard use. Models and downloads keeps the keyboard selection when the app model changes. Test dictation and Keyboard diagnostics are on the first page.
- Both What to Test translations cover saved choices, Parakeet controls with French selected and the new locations for microphone and vocabulary settings.
- The release configuration passed 1,986 tests, including all 48 focused checks. There were 39 optional skips and no failures. All 96 keyboard renders and 650 typing results matched the candidate.
- Verified the privacy manifests, app icon, notices, certificates, signatures, entitlements, profiles and matching crash symbols. All 41 updated strings match the Russian and Simplified Chinese catalogs. The archive, IPA, dSYMs and receipts are retained locally.
- Apple matched the 60,127,113-byte IPA and its checksum to build 24. Processing completed and Beta App Review approved it. English and Russian notes matched on readback. ZvuKey Internal and ZvuKey Public Beta both show Testing with notifications enabled. The [public invitation](https://testflight.apple.com/join/dpqkwrCE) remains open with a limit of 1,000 testers.

The 16 unfinished tasks and the physical iPhone checks moved to [build 25](./zvukey-hjnx--testflight-build-25-feedback-and-device-checks.md).
