---
# zvukey-y6lk
title: Sign and deliver the first ZvuKey TestFlight beta
status: in-progress
type: task
priority: normal
created_at: 2026-12-19T18:29:30Z
updated_at: 2026-12-19T18:58:51Z
---

Use the existing Apple account and ZvuKey record. Keep all signing material, personal data, logs, and artifacts out of Git. No App Store release.

- [x] Check the release inputs, account, signing identities and tester scope.
- [x] Use matching profiles to sign and verify the app, keyboard and widgets.
- [x] Upload the verified build and confirm Apple processing.
- [x] Verify the single internal invitation and record the outcome.

- [x] Configure a separate external group, Beta App Review and public link. Keep the internal invitation limited to the account holder.

- [ ] Check the public invitation after Apple reviews the build.

## Delivery

- Signed ZvuKey 1.0.0 (1) with the updated waveform icon. The iPhone simulator suite passed 1,466 tests with 24 skips. All 10 Fastlane tests passed with 124 assertions.
- Verified the app, keyboard and widgets against the signing team, embedded distribution profiles, signed entitlements and matching debug symbols. The app and keyboard share the registered App Group. The compiled icon matched the signed IPA.
- Apple processed the upload. One internal tester showed Invited. Saved English and Russian descriptions and testing instructions. Submitted the same build for external review with an open public link capped at 1,000.
- Apple reported a missing dSYM for the prebuilt CTranscribe framework. The published v0.6.0 XCFramework has no dSYM. No application or extension symbols are missing.

- The signed-in Xcode upload is documented alongside Fastlane API delivery. Verified the Xcode snippet with a stub under zsh and Bash. The shareable QR code decoded to the public link.
