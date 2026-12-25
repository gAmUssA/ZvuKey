---
# zvukey-csdu
title: Deliver ZvuKey 1.0.0 build 3 to TestFlight
status: completed
type: task
priority: normal
created_at: 2026-12-20T16:19:58Z
updated_at: 2026-12-25T16:49:50Z
parent: zvukey-vybv
---

Use the verified release sources and approved icon. Sign and check build 3 locally, deliver it through Xcode, and manage the existing internal and public beta groups in App Store Connect in the browser. Verify both localizations and the existing invitation. Leave API key setup for the next release.

## Release checks

- [x] Confirm latest main is included and preserve the owner’s app icon.
- [x] Check the Apple build list in Chrome. Builds 1 and 2 were both complete and available to both groups, with no other pending upload.
- [x] Sign the app, keyboard and widgets and verify their embedded distribution profiles, certificates, entitlements, architecture and matching dSYMs.
- [x] Compare all three bundle plists and 37 packaged resources with the tested build, including the swipe dictionary, locale tables, icons and privacy manifests.
- [x] Check upload and processing for 1.0.0 (3).
- [x] Verify English and Russian testing notes and both group assignments.
- [x] Check that the public invitation remains open with the existing limit.

The local release suite passed 1,535 tests with 17 optional skips. All 11 release UI checks, 10 Fastlane tests (124 assertions), source and binary privacy and naming checks passed. Physical microphone and Bluetooth tests remain for iPhone testers.

Xcode confirmed a single successful upload at 16:25 UTC on December 20, 2026. Apple reported the known missing dSYM for the prebuilt CTranscribe framework. The three first-party dSYMs match. Chrome showed the new upload in Processing, with the existing one-person internal group, configured feedback address and 1,000-person public link intact. The public page offered View in TestFlight.

App Store Connect marked the upload Complete. The browser showed ZvuKey Internal and ZvuKey Public Beta as available groups for the new build. Both What to Test localizations survived a reload.

Added the existing internal group. Submitted the same build for external beta review with automatic tester notifications enabled. At 16:35 UTC both group build lists independently showed Testing for builds 1, 2 and 3. The post-release invitation offered View in TestFlight, and both buttons on each language version of the product page linked to that invitation.

- [x] Check that the next-release documentation uses an unused build number and preserves the existing upload settings.

## Summary of Changes

Released ZvuKey 1.0.0 (3) to both existing TestFlight groups with English and Russian testing notes. Verified the live invitation and left builds 1 and 2 available. Kept the signed archive and receipts local. No App Store release, extra individual invitations or API key changes.

Updated the release guide to use build 4 as the next example and cover typing without Full Access. The seven shell examples passed syntax checks in zsh and Bash. Verified the fallback settings and arguments with an isolated stub and no second upload. For the next release, ask the owner to set up Fastlane API access locally and check the build list before signing.
