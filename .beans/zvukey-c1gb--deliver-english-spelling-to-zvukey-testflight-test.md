---
# zvukey-c1gb
title: Deliver English spelling to ZvuKey TestFlight testers
status: completed
type: task
priority: normal
created_at: 2026-12-23T02:33:05Z
updated_at: 2026-12-25T16:50:03Z
parent: zvukey-k593
---

Prepare the merged English dictation suggestion on the private release setup. Keep local signing files, icon edits and account details private.

- [x] Confirm the release source, app ID, next build and existing tester groups.
- [x] Include the approved waveform artwork and write English and Russian test notes.
- [x] Verify the release target, tests, profile and archive settings.
- [x] Build, export, inspect the signed beta and upload it with Fastlane.
- [x] Verify Apple processing, tester notes and both TestFlight groups.

Fetched origin and confirmed main at 0ae386b0. Merged into the local release checkout at 13fab013. Apple lists ZvuKey 1.0.0 builds 1–7 and no upload for 8. Both existing groups are active with a 1,000-person public link. Six development and distribution profiles matched valid local signing identities.

Confirmed the local red waveform inputs remained unchanged and the build 8 What’s New entry is present. Wrote private English and Russian What to Test notes. Tested the metadata and retry path with a fixture, previewed both localizations without writing to Apple, and confirmed the public invite before delivery.

Fastlane unit tests passed 10 tests and 124 assertions. The full iPhone 17 simulator run on iOS 27.0 passed 1,664 tests with 18 conditional skips and no failures. One of those skips ran separately in the GigaAM Dev-only lane and passed. Live Dev, Russian grammar and punctuation downloads worked. Synthetic English replay across three recognition paths matched the merged candidate on all 864 clips, with no offers for Russian controls or clear English. The 1,600 Russian swipes, Russian grammar and punctuation matched the prior beta. Removed the dedicated simulator. A signed Release device build for iOS 18 and later passed with Swift warnings as errors. Confirmed 1.0.0 (8) across all targets. The existing audio-session runtime warning remains tracked by zvukey-1gr2.

Fastlane build_beta and upload_beta succeeded. The archive and exported 56,976,596-byte IPA passed branding and privacy checks. Verified three matching arm64 dSYMs, identifiers, signatures, distribution profiles, shared group, iOS 18 target, compiled English spelling, Russian labels, and the exported waveform icon. Xcode reserved the upload without sending files. Confirmed that reservation was empty before uploading once. Apple received the checked IPA through Fastlane’s API-key configuration.

Apple linked the one upload to a valid 1.0.0 (8) build and finished with zero warnings and zero errors. Read both notes back exactly, assigned both existing groups and submitted once for Beta App Review. Confirmed IN_BETA_TESTING separately for ZvuKey Internal and ZvuKey Public Beta, the exact build in each group, automatic notifications, the unchanged public limit of 1,000 and an open invitation for both iPhone and Mac visitors.

## Summary of Changes

Delivered ZvuKey 1.0.0 (8) with optional English spelling after dictation to both TestFlight groups. Verified the bilingual notes, invitation and exact build. Retained the signed archive, symbols, IPA and delivery evidence in private build storage. Updated the local release guide for the next upload and the build 7 to 8 upgrade check.

The simulator used synthetic speech. Real accents, microphone latency and the keyboard in an unsent chat draft still need physical iPhone testing.
