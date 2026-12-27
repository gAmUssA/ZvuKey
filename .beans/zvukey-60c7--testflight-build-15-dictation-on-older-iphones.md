---
# zvukey-60c7
title: TestFlight build 15 — Dictation on older iPhones
status: completed
type: milestone
priority: normal
created_at: 2026-12-25T16:50:17Z
updated_at: 2026-12-27T02:43:04Z
---

ZvuKey 1.0.0 (15) adds one-message English dictation, recovery after empty GigaAM Dev results and opt-in diagnostic reports. Model defaults remain unchanged.

- [x] Keep Compact Ultra opt-in and keep the 110M study out of this release. Older-phone evidence is still pending in zvukey-78f7 and zvukey-3sef under build 16.
- [x] Confirm build 15 is available to the intended TestFlight groups before closing this milestone.

## Build 15 scope

- [x] Offer English for one keyboard recording and preserve all saved choices.
- [x] Offer a fresh English recording if a local Dev attempt with audible speech produced no text. Keep silence and cancellations quiet.
- [x] Show the latest local dictation outcome and timing only with permission. Keep audio and text out of the report.
- [x] Test the shared contracts, keyboard UI and settings, then sign and distribute the verified build. Keep model trials opt-in.

## Distribution

- [x] Verify the Compact Ultra configuration with a fresh simulator and record the tested main commit.
- [x] Check the signed app, keyboard, widget, symbols and IPA before upload.
- [x] Confirm Apple links the same IPA to 1.0.0 (15) and read back both languages of the tester notes.
- [x] Confirm both existing groups, notifications and the public invitation with its 1,000-person limit.

## Before distribution

- The final public simulator run passed 1,803 tests with 22 conditional skips and no failures. A separate optimized run with pinned local speech fixtures passed 19 of 19 tests. See zvukey-iaf1 for aggregate results.
- The Compact Ultra project passed 247 focused checks. On a fresh iPhone 17e simulator, `bundle exec fastlane ios verify` passed 1,804 tests with 21 conditional skips and zero failures at the release commit. The additional test verified and compiled the optional Compact Ultra asset. It remains opt-in.
- English typing output, all four suggestion tables and quality metrics matched the main baseline in both deterministic replays. Both ran without the optional typing model. The real-thumb checks passed.
- Checked English and Russian menus, retry and dismissal, the opt-in diagnostics screen and report removal. The tracker for one intermittent system-dictionary result is zvukey-fdkq. No microphone, Bluetooth or physical iPhone tests have been run for this build.

## Release source

Fastlane built the release from `main` at `1b02feca4d66a887569d6c1c94f04d33c0e0ee71`, after [PR #36](https://github.com/gAmUssA/ZvuKey/pull/36) and [PR #37](https://github.com/gAmUssA/ZvuKey/pull/37). Its tree matched the tested commit `30e8ead9`. Verification, signing and upload used `ZVUKEY_COMPACT_ULTRA=1`. See the [phone checklist](../ios/docs/testflight.md#upgrade-from-build-14-to-build-15) and [What to Test](../ios/docs/testflight.md#what-to-test-in-build-15).

The bilingual menu and retry label fit an iPhone SE (3rd generation) simulator on iOS 27.0. The preview showed English and hid the saved translation badge during the recording. See zvukey-qz3y. This UI check did not use a microphone. The physical-device and repeatability checks remain open under build 16.

## Signed package

The app, keyboard and widget were signed for the same team with matching distribution profiles, entitlements and arm64 debug symbols. The app and keyboard shared the expected App Group. The archive and exported IPA passed the binary privacy and branding checks. The package includes the Compact Ultra notice and omits downloaded model weights. The prebuilt CTranscribe framework still lacks a matching dSYM.

The IPA is 57,570,587 bytes. The signing Mac retained the archive, IPA, SHA-256 checksum and both sets of tester notes. The exported upload reservation matched the local Xcode record and had zero files before Fastlane uploaded the IPA.

## Summary of Changes

On December 26, 2026 (US Eastern), Apple approved ZvuKey 1.0.0 (15) for TestFlight. App Store Connect linked the completed upload to the valid iOS build. The delivered IPA size matched the signed export. Apple reported no delivery warnings or errors.

- ZvuKey Internal and ZvuKey Public Beta both showed `IN_BETA_TESTING` for build 15, with automatic notifications enabled.
- Read back What to Test in English and Russian. Both matched the release guide exactly (885 and 980 characters).
- The public invitation returned HTTP 200 and displayed “Join the ZvuKey beta.” The 1,000-tester limit and feedback stayed enabled.

Build 16 holds the open device comparisons, speech and microphone checks, and Russian autocorrect follow-up. Build 15 changes the recovery options. Its effect on real accented speech remains unmeasured.
