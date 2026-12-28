---
# zvukey-bl0x
title: TestFlight build 17 — Bilingual typing and dictation checks
status: in-progress
type: milestone
priority: normal
created_at: 2026-12-25T16:50:22Z
updated_at: 2026-12-28T08:41:17Z
---

Build 17 adds Fix Layout, individual VoiceOver keys, reliable Russian autocorrect, additional Russian grammar checks and a guided local dictation comparison. Keep the App Store readiness work separate. TestFlight distribution and App Store submission are separate decisions.

- [ ] Review the signed candidate, privacy disclosures, listing, support pages and setup instructions against the beta.
- [ ] Confirm build 17 is available to the intended TestFlight groups before closing this milestone.

## Follow-up from build 16

Keep the [build 16 upgrade checks](../ios/docs/testflight.md#upgrade-from-build-15-to-build-16) with the other physical iPhone checks. Listen to the file names and sizes in VoiceOver. Compare the app and keyboard copies on an older device with Full Access. Check cancellation, switching apps, restoring the keyboard copy and the existing dictation and typing settings.

- [x] Compare fresh and repeated English replays. Check the German baseline before selecting any matching upstream fixes.
- [ ] Verify Model files and keyboard copy removal on an iPhone with spoken VoiceOver.

Track the open device comparisons, microphone transitions, dictation model selection, split keypad and Russian dictionary case separately. Keep the small app model study distinct from the optional Compact Ultra trial. These are follow-ups, with no change to the default model.

## Build 17 verification

- [x] Publish the five changes in the in-app release notes and prepare English and Russian phone checks.
- [x] Run simulator tests and the unsigned archive before distribution. Keep the signed build separate.

## Implementation

- zvukey-30dq adds English and Russian layout recovery with preview and Undo.
- zvukey-fdkq keeps common Russian words intact after a nearby last tap.
- zvukey-uzw7 exposes individual letter, number and symbol keys. Listen on an actual phone before closing the device check.
- zvukey-sd1z expands manual Russian grammar checks and app practice examples.
- zvukey-nua6 compares two opt-in local keyboard reports without a second saved entry.

No model, endpoint or speech preference changes. The in-app notes start at 1.0.0 build 17. The [upgrade and tester guide](../ios/docs/testflight.md#upgrade-from-build-16-to-build-17) includes both languages. No upload or physical iPhone result recorded yet.

## Local verification for build 17

Tested the iPhone sources at c7dbfa82 with Xcode 27.3 on disposable iOS 27.0 simulators. The public suite and the optional Compact Ultra suite each passed 1,845 tests with 27 conditional skips and zero failures. The public run included the render fixtures and the Compact Ultra run included both real GigaAM decoders with synthetic clips. The separate five GigaAM tests also passed on the public project. The optional FluidAudio diagnostics remain tracked in zvukey-l4ip.

The installed keyboard worked in a separate app on the iPhone SE simulator with Full Access off. Applied and undid the three Russian layouts, reverse QWERTY, the original Дети играет в парк example and a lowercase chat sentence. Typing спасибл then Space inserted спасибо. The English and Russian guides handled a failed attempt, a retry and matching or different model reports on the small screen. All timings in the UI tests were synthetic. Simulator VoiceOver read English and Russian keys. Separate tests verified activation and alternate actions. Physical phone checks remain open.

On the Russian development set the offline checker went from 163 to 218 exact corrections out of 257. Proofbird went from 213 to 239. Both preserved all 384 correct inputs and matched 376 chat pairs. No model weights or personal messages were added.

With both deterministic hashing variables set to 1 the 2,000-sentence English replay matched ae750556 byte for byte for each simulator state. Noisy WER was 4.05%, clean changes 0.10%, and both critical cases passed. The first run kept 430/724 names, then 429/724 on repeat, as tracked in zvukey-2byw. The optional neural language model was absent. The separate German test reproduced the existing 0/52 ß failure and a missing simulator lexicon on both revisions. Inputs, outputs and scores were identical. No German fix or change to the gate thresholds. See zvukey-agrx.

`ZVUKEY_COMPACT_ULTRA=1 bundle exec fastlane ios archive_unsigned version:1.0.0 build:17` passed the identity, version, privacy and branding checks for all three bundles. This is preflight only. No signing, TestFlight upload or device speed claim.

The optimized typing comparison kept 80/80 retypes, zero clean false corrections and all 400 top-three hits per Russian swipe layout. See zvukey-2byw for the changing English completion lists and the independent check of inserted words.
