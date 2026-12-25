---
# zvukey-ym86
title: Deliver ZvuKey 1.0.0 build 11 to both TestFlight groups
status: completed
type: task
priority: normal
created_at: 2026-12-24T15:44:28Z
updated_at: 2026-12-25T16:50:09Z
parent: zvukey-hn6j
---

Release the integrated Russian Quick Fix and optional Rewrite changes from zvukey-vbet and zvukey-m25b. Use the existing Fastlane project, App Store Connect API and beta groups. Preserve earlier archives.

- [x] Confirm build availability, group identity and signing setup.
- [x] Check the integrated project, Fastlane, iPhone suite, branding and privacy.
- [x] Prepare English and Russian What to Test notes.
- [x] Sign and inspect the exact IPA, profiles, extensions and symbols.
- [x] Upload once, then verify processing and delivery with Apple.
- [x] Verify both localizations, tester access, public link and notifications.
- [x] Record the release and update the next-build checklist.

Before signing, Fastlane Pilot listed 1.0.0 (10) as the latest build. App Store Connect had no build 11 or pending upload for it. The saved app and both group IDs match the previous release. The invitation is open with a 1,000-person limit. Verified development and distribution profiles for all three targets.

The en-US and ru notes cover a Russian correction, two optional rewrites, Apply and Undo, and optional punctuation review after dictation. Verified the examples and localized buttons. The Fastlane API preview on the last build was read-only. Local fixtures covered group assignment and duplicate prevention.

Checked the integrated source at 625eba8f against public 60017966. Fastlane passed all 124 assertions. Before upload, the iPhone suite plus additional fixtures passed 1,754 distinct tests with 11 conditional skips and no failures. The separate GigaAM Dev handoff passed. Source name and privacy checks, SwiftLint on 24 changed files, the secret scan and the strict Release device build passed. On 257 Russian examples the built-in check matched 163 reference corrections and the optional pack matched 213. Both left all 384 correct controls unchanged. All four swipe results, the bilingual 48-clip comparison and the English spelling scores matched build 10.

Fastlane signed 1.0.0 (11) and exported one IPA. Verified the archive and IPA separately. Distribution profiles, entitlements, app group, deployment target, privacy, icon and all three arm64 dSYMs match. The app and keyboard contain all 32 updated strings in both Russian and Simplified Chinese. Checked the Rewrite code in the extension and verified that private inputs and optional weights are absent. Apple created one empty upload reservation during export.

Fastlane uploaded one verified ZvuKey 1.0.0 (11) IPA. Its digest is unchanged. The App Store Connect API linked that same upload to the iOS build. Apple reports COMPLETE and VALID with no delivery errors or warnings. The delivered size matches the signed IPA.

App Store Connect returned exact English and Russian What to Test notes. Assigned the two existing groups and submitted build 11 for Beta App Review. Both ZvuKey Internal and ZvuKey Public Beta list 1.0.0 (11) as IN_BETA_TESTING. Automatic notifications are enabled. The unchanged invitation showed the join page for both iPhone and Mac user agents with the existing 1,000-person cap. Fastlane Pilot lists the new build.

Saved the signed archive, IPA, matching dSYMs and local delivery evidence outside Git. Updated the phone checklist and the commands for the next unused build. An additional optimized run passed all four previously conditional checks. In total, 1,758 distinct tests passed, seven were skipped and none failed. All 6,002 output strings and quality metrics matched. The ordered suggestion comparison differed at three letters. Tracked the nine comparison runs in zvukey-2byw.

## Summary of Changes

Released ZvuKey 1.0.0 (11) through Fastlane with optional on-device Rewrite, more Russian grammar rules and dictation punctuation. Apple confirmed both existing groups are testing the same build, with English and Russian notes and notifications enabled. The public invitation remains open for up to 1,000 people. Updated ios/docs/testflight.md for phone checks and future uploads.

Verification used synthetic inputs on an iPhone 17 simulator running iOS 27.0. Both Apple Speech file probes returned “Model not available”. The GigaAM checks passed. Physical iPhone results are pending. Seven conditional checks require optional model references, external reference data or recorded input. English suggestion reports varied across replays with the same accuracy. See zvukey-2byw.
