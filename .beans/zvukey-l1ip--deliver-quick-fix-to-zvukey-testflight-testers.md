---
# zvukey-l1ip
title: Deliver Quick Fix to ZvuKey TestFlight testers
status: completed
type: task
priority: normal
created_at: 2026-12-21T17:38:36Z
updated_at: 2026-12-25T16:49:56Z
parent: zvukey-sgj1
---

Deliver the Quick Fix release from zvukey-ro7l through Fastlane to the two existing TestFlight groups. Keep the current invitation and audience. No production submission.

- [x] Confirm app identity, build number, Apple key access and signing.
- [x] Verify the release candidate and prepare English and Russian What to Test.
- [x] Sign and validate the archive, exported IPA and symbols.
- [x] Upload once and verify processing and localized notes through the API.
- [x] Verify testing in both groups, automatic notification and the public invitation.

## Summary of Changes

Fastlane delivered ZvuKey 1.0.0 (5), including the on-demand Quick Fix grammar check. Apple accepted the upload with no reported errors or warnings. Both English and Russian What to Test entries matched the local notes when read back. No production App Store submission was made.

After one Beta App Review submission, Apple reported IN_BETA_TESTING for ZvuKey Internal and ZvuKey Public Beta. Both group lists included build 5. Automatic notifications were enabled. The public invitation offered View in TestFlight and retained its 1,000-tester cap.

The iPhone simulator suite passed 1,580 tests with 23 optional skips. This included Quick Fix, split layouts, and the Dev-only keyboard handoff with synthetic Russian speech. The existing audio-session warning remains tracked in zvukey-1gr2. The 10 Fastlane, 44 relay and 28 project-script tests passed.

Verified the signed archive and exported IPA, including app and extension identities, provisioning profiles, App Group, first-party dSYMs, branding, privacy and absence of audio and speech weights. Kept the archive and symbols locally. The updated guide covers testing Quick Fix on an iPhone and checking the next available build number. All seven command examples passed Bash and Zsh syntax checks. Installation on a physical iPhone remains a tester check.
