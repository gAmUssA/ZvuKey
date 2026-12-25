---
# zvukey-whx2
title: Deliver the English-only shortcut to both TestFlight groups
status: completed
type: task
priority: normal
created_at: 2026-12-24T05:26:06Z
updated_at: 2026-12-25T16:50:05Z
parent: zvukey-i610
---

Ship 1.0.0 build 9 through the existing private Fastlane setup after verifying the release source. Preserve the local icon, signing configuration and public beta settings.

- [x] Check build and group availability and prepare localized test notes.
- [x] Verify the selected commit and iPhone tests with the personal setup.
- [x] Inspect the signed archive, app and extensions and deliver the IPA once.
- [x] Read back both notes, assign both existing groups and check beta status.

The read-only Fastlane build list and Apple API both confirmed 1.0.0 build 8 as the last build and no existing build 9 upload. Confirmed ZvuKey Internal and ZvuKey Public Beta. English and Russian notes passed the metadata fixture and read-only preview.

The private build 9 suite passed 1,692 tests and conditionally skipped 18. The additional Dev-only check caught the release harness expecting Multilingual for both models. Both result owners report Dev when it supplied the result. Verify each against the model requested by the fixture and retain the existing transcript and delivery assertions.

PR #17 merged at 1763ae92. No push workflows matched. The exact public commit passed 1,691 tests with 17 conditional skips. Both 2,000-sentence replays matched the release 8 outputs. Corrected only the private fixture expectation. Both GigaAM variant tests passed together, including the Dev-only path. The personal Fastlane tests, separate Dev run, replays and signed Release build passed.

Verified the app, keyboard and widget signatures and matching arm64 symbols in the archive and IPA. Confirmed an empty App Store Connect reservation from this export and a single uploaded asset from the signed file.

Apple accepted one upload. The archive checker now checks the Dev recognizer, result metadata, model markers, the two extension symbol sets and localized controls. It no longer depends on an old hardcoded log message. The icon matched build 8. The final suite passed 1,693 tests with 17 conditional skips and no failures. Both local GigaAM variants passed in the full run and separately. A known AVAudioSession runtime diagnostic remains in the simulator test. See zvukey-1gr2.

## Summary of Changes

Delivered 1.0.0 (9) from public merge 1763ae92 and the private release harness. Both localized What to Test notes matched on readback. Verified the same build from each group and the upload record. Both internal and external states were IN_BETA_TESTING. Notifications were enabled, and the existing public invitation returned the join page for iPhone and Mac with its 1,000-person limit. Apple reported no delivery warnings or errors. No production App Store submission, new speech model or physical device test. Keep the signed files, API credentials and local verification receipt private.
