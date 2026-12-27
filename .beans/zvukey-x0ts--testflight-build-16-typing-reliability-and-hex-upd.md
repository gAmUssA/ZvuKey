---
# zvukey-x0ts
title: TestFlight build 16 — Model files
status: completed
type: milestone
priority: normal
created_at: 2026-12-25T16:50:19Z
updated_at: 2026-12-27T05:45:24Z
---

Show the size of each file group on the Russian and English page. Keep the existing speech models and optional Compact Ultra trial. Track broader typing, Hex and device comparisons separately.

- [x] Verify localized file totals, incomplete installs, the separate keyboard copy and typing behavior.
- [x] Sign the verified main commit with the Compact Ultra trial and check the package before upload.
- [x] Match the processed upload to the IPA and read back both translations of What to Test.
- [x] Confirm build 16 is available to the intended TestFlight groups before closing this milestone.

## Phone checks after build 15

Keep the Compact Ultra keyboard trial (zvukey-78f7) separate from the small app model study (zvukey-3sef). Neither has the older-phone measurements needed to change a default. Check microphone transitions (zvukey-1gr2), model selection (zvukey-3anw) and English retries with consenting speakers (zvukey-iaf1). Use the [build 15 checklist](../ios/docs/testflight.md#upgrade-from-build-14-to-build-15). Keep the Russian spelling case (zvukey-fdkq) with the repeatable typing checks.

## Release candidate

[PR #39](https://github.com/gAmUssA/ZvuKey/pull/39) introduced Model files, the update sheet and bilingual test notes. The release checkout used merged main at `375593ed45cf64dad71289779accf74fbdc9f1e6`. The app reads known file sizes and install receipts. It keeps no inventory and adds no keyboard work. For a live example, turning off the keyboard copy left Dev and both Russian packs installed and changed the total from 701.3 MB to 446.3 MB. Restoring it returned the total to 701.3 MB.

- The public project passed 1,816 tests with 21 conditional skips on a fresh iPhone 17e simulator. The build 16 run used warnings as errors for the ZvuKey targets. Fastlane repeated the same result on the PR commit.
- The clean release project used `ZVUKEY_COMPACT_ULTRA=1` and the existing pinned FluidAudio revision. With `TEST_RUNNER_ZVUKEY_EXPECT_COMPACT=1` and `TEST_RUNNER_ZVUKEY_COMPACT_DOWNLOAD=1`, Fastlane passed 1,817 tests with 20 conditional skips and no failures. The additional pass covered the optional encoder download, verification, compilation and removal. The suite included real Dev, grammar and punctuation installs, synthetic Russian speech and keyboard renders.
- All 12 ModelFileUsageTests passed in both configurations. Six local UI tests on iOS 27.0 covered the two languages, system accessibility audits, larger text, both keyboard copy states, What's New and cancellation on the iPhone SE simulator. Physical iPhone behavior and spoken VoiceOver still need the [build 16 checks](../ios/docs/testflight.md#upgrade-from-build-15-to-build-16).
- With both deterministic hashing variables set and the optional neural typing model off, all 6,002 English outputs, suggestions and quality results were identical to the previous main revision. The Russian swipe accuracy checks passed for all four layouts.

The optional Russian comparison passed all three cases on a separate simulator. Quick Fix matched 163 of 257 references with the built-in checks and 213 with Proofbird. Neither changed any of the 384 clean controls. Chat variants agreed in all 376 cases for both paths. Dictation review matched 11 of 12 references with basic checks and 12 with RUPunct. Both left the 199 clean controls unchanged.

## Signed package

Fastlane signed version 1.0.0 (16) from the clean release checkout. The app, keyboard and widget each passed the distribution profile, signature, entitlement and arm64 symbol checks. The app and keyboard shared the expected App Group. The archive and export passed the privacy checks. The IPA contains the 20 changed Russian and Simplified Chinese translations, both Compact Ultra notices and no downloaded model weights. The app icon matches build 15.

The signed IPA is 57,625,101 bytes. The export reservation in App Store Connect matched the local export and showed no files or upload date before Fastlane sent the IPA.

## Summary of Changes

Apple approved ZvuKey 1.0.0 (16) for TestFlight on December 27, 2026 (US Eastern). App Store Connect linked the completed upload to the valid iOS build. The IPA size matched the signed export. Apple reported zero errors and zero warnings for the delivery. The signing Mac retained the IPA, SHA-256 checksum, archive, symbols, both sets of notes and test evidence.

- ZvuKey Internal and ZvuKey Public Beta both listed build 16 and reported `IN_BETA_TESTING`. Automatic notifications were on.
- The English and Russian What to Test text matched the [release guide](../ios/docs/testflight.md#what-to-test-in-build-16) exactly at 657 and 758 characters.
- The [public invitation](https://testflight.apple.com/join/dpqkwrCE) returned HTTP 200 and displayed “Join the ZvuKey beta.” Feedback and the 1,000-tester limit remained enabled.

Build 17 carries the eleven open hardware, typing, diagnostics and Hex follow-ups. This release changes how the app explains file sizes and copies. It keeps the same models and defaults.
