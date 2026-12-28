---
# zvukey-bl0x
title: TestFlight build 17 — Bilingual typing and dictation checks
status: completed
type: milestone
priority: normal
created_at: 2026-12-25T16:50:22Z
updated_at: 2026-12-28T23:07:29Z
---

Build 17 adds Fix Layout, individual VoiceOver keys, reliable Russian autocorrect, additional Russian grammar checks and a guided local dictation comparison. Keep the App Store readiness work separate. TestFlight distribution and App Store submission are separate decisions.

- [x] Check the signed TestFlight candidate, its privacy manifests and the tester instructions. The separate review of App Store disclosures, listing and support pages remains open in zvukey-o3yw.
- [x] Match Apple's completed upload to the signed IPA and read back both What to Test translations.
- [x] Confirm build 17 is available to the intended TestFlight groups before closing this milestone.

## Follow-up from build 16

Keep the [build 16 upgrade checks](../ios/docs/testflight.md#upgrade-from-build-15-to-build-16) with the other physical iPhone checks. Listen to the file names and sizes in VoiceOver. Compare the app and keyboard copies on an older device with Full Access. Check cancellation, switching apps, restoring the keyboard copy and the existing dictation and typing settings.

- [x] Compare fresh and repeated English replays. Check the German baseline before selecting any matching upstream fixes.

The device check for Model files and keyboard copy removal with spoken VoiceOver remains open under build 18 (zvukey-7gjd).

Track the open device comparisons, microphone transitions, dictation model selection and split keypad separately. The Russian dictionary fix is in zvukey-fdkq. Keep the small app model study distinct from the optional Compact Ultra trial. These are follow-ups, with no change to the default model.

## Build 17 verification

- [x] Publish the five changes in the in-app release notes and prepare English and Russian phone checks.
- [x] Run simulator tests and the unsigned archive before distribution. Keep the signed build separate.

## Implementation

- zvukey-30dq adds English and Russian layout recovery with preview and Undo.
- zvukey-fdkq keeps common Russian words intact after a nearby last tap.
- zvukey-uzw7 exposes individual letter, number and symbol keys. Listen on an actual phone before closing the device check.
- zvukey-sd1z expands manual Russian grammar checks and app practice examples.
- zvukey-nua6 compares two opt-in local keyboard reports without a second saved entry.

No model, endpoint or speech preference changes. The in-app notes start at 1.0.0 build 17. The [upgrade and tester guide](../ios/docs/testflight.md#upgrade-from-build-16-to-build-17) includes both languages. Physical iPhone results remain open.

## Local verification for build 17

Tested the iPhone sources at c7dbfa82 with Xcode 27.3 on disposable iOS 27.0 simulators. The public suite and the optional Compact Ultra suite each passed 1,845 tests with 27 conditional skips and zero failures. The public run included the render fixtures and the Compact Ultra run included both real GigaAM decoders with synthetic clips. The separate five GigaAM tests also passed on the public project. The optional FluidAudio diagnostics remain tracked in zvukey-l4ip.

The installed keyboard worked in a separate app on the iPhone SE simulator with Full Access off. Applied and undid the three Russian layouts, reverse QWERTY, the original Дети играет в парк example and a lowercase chat sentence. Typing спасибл then Space inserted спасибо. The English and Russian guides handled a failed attempt, a retry and matching or different model reports on the small screen. All timings in the UI tests were synthetic. Simulator VoiceOver read English and Russian keys. Separate tests verified activation and alternate actions. Physical phone checks remain open.

On the Russian development set the offline checker went from 163 to 218 exact corrections out of 257. Proofbird went from 213 to 239. Both preserved all 384 correct inputs and matched 376 chat pairs. No model weights or personal messages were added.

With both deterministic hashing variables set to 1 the 2,000-sentence English replay matched ae750556 byte for byte for each simulator state. Noisy WER was 4.05%, clean changes 0.10%, and both critical cases passed. The first run kept 430/724 names, then 429/724 on repeat, as tracked in zvukey-2byw. The optional neural language model was absent. The separate German test reproduced the existing 0/52 ß failure and a missing simulator lexicon on both revisions. Inputs, outputs and scores were identical. No German fix or change to the gate thresholds. See zvukey-agrx.

`ZVUKEY_COMPACT_ULTRA=1 bundle exec fastlane ios archive_unsigned version:1.0.0 build:17` passed the identity, version, privacy and branding checks for all three bundles. This unsigned archive covered preflight only. The separate signed export is recorded below.

The optimized typing comparison kept 80/80 retypes, zero clean false corrections and all 400 top-three hits per Russian swipe layout. See zvukey-2byw for the changing English completion lists and the independent check of inserted words.

## TestFlight candidate

[PR #41](https://github.com/gAmUssA/ZvuKey/pull/41) merged the five changes into main at `80431ad007d93a657a87b6623cc90797b08ee413`. Fastlane used a clean checkout of that commit with `ZVUKEY_COMPACT_ULTRA=1`, Xcode 27.3 and the existing shared app identity. Compact Ultra remains opt-in. No model download is required for the five changes.

The release simulator run on iPhone 17e with iOS 27.0 passed 1,850 of 1,872 tests. The other 22 require optional assets, a separate benchmark, live downloads or a device. No test failed. Both GigaAM decoders used synthetic speech. The Russian comparison reproduced 218/257 offline and 239/257 with Proofbird, with all 384 clean controls unchanged and 376/376 chat variants matching on each path. Fastlane's own 12 tests passed all 140 assertions.

The 57,855,998-byte IPA passed signing, distribution profile, App Group, privacy and arm64 symbol checks for the app, keyboard and widget. The app icon matched the archive and build 16 after decoding. The export included all 80 updated strings in Russian and Simplified Chinese and both Compact Ultra notices. It excluded personal configuration and downloaded model weights.

## Summary of Changes

Apple approved ZvuKey 1.0.0 (17) for TestFlight on December 28, 2026. App Store Connect linked the completed upload to the valid iOS build. The file size and checksum matched the signed IPA. Apple reported zero errors and zero warnings for the upload.

- ZvuKey Internal and ZvuKey Public Beta both list build 17 with `IN_BETA_TESTING`. Automatic notifications are on.
- Apple returned the exact [What to Test text](../ios/docs/testflight.md#what-to-test-in-build-17) in English (734 characters) and Russian (846 characters).
- The [public invitation](https://testflight.apple.com/join/dpqkwrCE) returned HTTP 200. The 1,000-tester limit and feedback address are unchanged.

The signing Mac retains the IPA, checksum, archive, symbols, test results and tester notes. The [build 18 draft](zvukey-7gjd--testflight-build-18-feedback-and-iphone-checks.md) carries 13 open items. Physical iPhone results and App Store readiness remain open.
