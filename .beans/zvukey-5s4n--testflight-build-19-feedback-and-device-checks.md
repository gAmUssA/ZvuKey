---
# zvukey-5s4n
title: TestFlight build 19 — Rumble 2 Flash and GigaAM Dev
status: completed
type: milestone
priority: normal
created_at: 2026-12-30T08:10:02Z
updated_at: 2026-12-31T04:43:12Z
---

Build 19 adds [Rumble 2 Flash](../ios/docs/dictation.md#rumble-2-flash) as an optional download for short Russian or English keyboard dictation. GigaAM Dev now checks for speech before interpreting steady background noise. Existing model choices and the default on-device route are unchanged.

- [x] Confirm the tested main commit, Apple app, free build number and both existing tester groups.
- [x] Check the signed IPA, profiles, App Group, symbols, privacy, translations and model notices. Prepare both versions of What to Test.
- [x] Send the checked IPA with Fastlane and verify that Apple received both upload files.
- [x] Verify that Apple’s completed upload matches the local IPA and links to the valid build.
- [x] Read back both translations and assign the exact build to the internal and public groups.
- [x] Confirm Testing in each group, Beta App Review approval, automatic notifications and the public invitation.

## Release source

[PR #46](https://github.com/gAmUssA/ZvuKey/pull/46) merged the candidate into main at `d289352c8e88927b4dccf8e558e1e7408a0e289e`. Fastlane used the shared identity, version 1.0.0, build 19 and `ZVUKEY_COMPACT_ULTRA=1`. The standard and Compact Ultra builds both passed unsigned archive checks.

The [next milestone](zvukey-xm4d--testflight-build-20-feedback-and-device-checks.md) carries the iPhone checks, including Rumble memory use, successful Apple fallback and GigaAM Dev with human voices (zvukey-1un4). See the [test plan](../ios/docs/testflight.md#try-rumble-and-gigaam-dev-in-build-19).

## Summary of Changes

- Apple approved ZvuKey 1.0.0 (19) for beta testing on 2026-12-31 UTC. App Store Connect showed `IN_BETA_TESTING` for ZvuKey Internal and ZvuKey Public Beta. Automatic notifications were enabled. The [public invitation](https://testflight.apple.com/join/dpqkwrCE) opened with the existing limit of 1,000 testers.
- Both versions of [What to Test](../ios/docs/testflight.md#what-to-test-in-build-19) matched Apple’s records. The notes cover setup, the eight-second Rumble limit, what happens under memory pressure and how to check GigaAM Dev with fan noise and quiet speech.
- Verified signing, bundle IDs, the shared App Group, privacy manifests, notices and symbols for the app and extensions. The IPA contains no optional speech weights. Apple’s checksum and upload record matched the signed export. Retained the archive, dSYMs and receipt locally.
- The simulator suite passed 1,905 tests, including all 20 Rumble checks, with 34 conditional skips and no failures. A fresh iPhone 17e simulator passed 67 focused checks with no skips. The existing FluidAudio warnings remain tracked in zvukey-l4ip.
- Kept the three completed tasks here. Moved 17 open items to the draft build 20 milestone. Real iPhone memory use, successful same-language Apple fallback and quiet human speech still need the [device comparison](zvukey-1un4--measure-rumble-and-gigaam-dev-on-a-lower-memory-ip.md).
