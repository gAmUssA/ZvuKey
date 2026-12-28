---
# zvukey-bl0x
title: TestFlight build 17 — Bilingual typing and dictation checks
status: in-progress
type: milestone
priority: normal
created_at: 2026-12-25T16:50:22Z
updated_at: 2026-12-28T08:10:40Z
---

Build 17 adds Fix Layout, individual VoiceOver keys, reliable Russian autocorrect, additional Russian grammar checks and a guided local dictation comparison. Keep the App Store readiness work separate. TestFlight distribution and App Store submission are separate decisions.

- [ ] Review the signed candidate, privacy disclosures, listing, support pages and setup instructions against the beta.
- [ ] Confirm build 17 is available to the intended TestFlight groups before closing this milestone.

## Follow-up from build 16

Keep the [build 16 upgrade checks](../ios/docs/testflight.md#upgrade-from-build-15-to-build-16) with the other physical iPhone checks. Listen to the file names and sizes in VoiceOver. Compare the app and keyboard copies on an older device with Full Access. Check cancellation, switching apps, restoring the keyboard copy and the existing dictation and typing settings.

- [ ] Compare fresh and repeated English replays. Check the German baseline before selecting any matching upstream fixes.
- [ ] Verify Model files and keyboard copy removal on an iPhone with spoken VoiceOver.

Track the open device comparisons, microphone transitions, dictation model selection, split keypad and Russian dictionary case separately. Keep the small app model study distinct from the optional Compact Ultra trial. These are follow-ups, with no change to the default model.

## Build 17 verification

- [x] Publish the five changes in the in-app release notes and prepare English and Russian phone checks.
- [ ] Run simulator tests and the unsigned archive before distribution. Keep the signed build separate.

## Implementation

- zvukey-30dq adds English and Russian layout recovery with preview and Undo.
- zvukey-fdkq keeps common Russian words intact after a nearby last tap.
- zvukey-uzw7 exposes individual letter, number and symbol keys. Listen on an actual phone before closing the device check.
- zvukey-sd1z expands manual Russian grammar checks and app practice examples.
- zvukey-nua6 compares two opt-in local keyboard reports without a second saved entry.

No model, endpoint or speech preference changes. The in-app notes start at 1.0.0 build 17. The [upgrade and tester guide](../ios/docs/testflight.md#upgrade-from-build-16-to-build-17) includes both languages. No upload or physical iPhone result recorded yet.
