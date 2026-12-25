---
# zvukey-rl3z
title: Deliver ZvuKey 1.0.0 build 10 to both TestFlight groups
status: completed
type: task
priority: normal
created_at: 2026-12-24T13:10:26Z
updated_at: 2026-12-25T16:50:07Z
parent: zvukey-ge22
---

Ship the tested build 10 from the private release checkout using Fastlane and the existing App Store Connect API access.

- [x] Confirm the app, build number, existing groups, English and Russian notes and test evidence.
- [x] Verify the personal iPhone test run and check signed app, keyboard, widget, icon and debug symbols.
- [x] Upload the exact signed IPA once and confirm successful processing.
- [x] Verify both localizations, group assignments, notification settings and the existing invitation.

The release tree matches the tested private integration of PR #18. Apple reported build 9 in testing for both groups and no upload for 10. Both draft localizations and the existing invitation with its 1,000-person limit were verified.

The full Fastlane suite passed 1,717 tests with 17 optional skips. Six additional fixture checks brought that to 1,723 distinct passes and 11 skips. Both GigaAM paths passed, including the separate Dev-only download. The Apple speech probe reported unavailable English and Russian speech models. The signed archive and IPA passed branding, privacy, app group, signing and symbol checks. The icon matched signed build 9 and the unsigned release.

Fastlane sent one verified IPA. Apple linked the upload to build 10, reported COMPLETE and VALID with no delivery warnings or errors, and had empty English and Russian build notes.

The App Store Connect API returned both saved notes exactly, the two original groups with the same build, and notifications enabled. Fastlane Pilot listed build 10. The existing invitation returned the join page for both iPhone and Mac.

## Summary of Changes

Released ZvuKey 1.0.0 (10) to ZvuKey Internal and ZvuKey Public Beta from the verified private integration of public PR #18. Both groups returned IN_BETA_TESTING. Kept the 1,000-person public link, updated the local checklist and retained the archive, debug symbols and delivery receipt outside Git. Physical iPhone timing, Bluetooth, Apple Speech and natural accents remain device checks.
