---
# zvukey-5s4n
title: TestFlight build 19 — Feedback and device checks
status: draft
type: milestone
priority: normal
created_at: 2026-12-30T08:10:02Z
updated_at: 2026-12-31T03:44:21Z
---

Use [build 18 feedback](../ios/docs/testflight.md#upgrade-from-build-17-to-build-18) to prioritize the next beta. Build 19 is a provisional target. Keep App Store submission separate (zvukey-o3yw).

- [ ] On an iPhone, check the update over build 17, including users who upgraded from 16. Verify saved layouts, installed models, report consent, Fix Layout preview and Undo, Russian autocorrect and Quick Fix in another app.
- [ ] Verify Model files and keyboard copy removal on an iPhone with spoken VoiceOver. Check English and Russian keys on both halves, including ё and ъ (zvukey-uzw7). In the compact bar, verify that only the visible controls can receive focus and the recording timer starts with audio.
- [ ] Try TinyASR Lite on an older iPhone in Notes. Test offline startup, cancellation, interruptions, short phrases and longer recordings. Verify Russian, English and Ukrainian separately and report any fallback. Keep recordings and private text out of reports.
- [ ] Use the guided dictation test to compare cold and warm runs only when the recognizer, location and fallback reason match. Record time after Stop and any memory warnings. Track Compact Ultra (zvukey-78f7) separately from smaller app models (zvukey-3sef).
- [ ] On the full and split keyboards, try the optional Delete slider. Verify preview, reversal, field changes and ordinary deletion with the switch off.
- [ ] Run release checks on the selected changes. Verify the processed build, both What to Test translations and both tester groups before closing the milestone.

The build 19 candidate adds the GigaAM Dev noise check (zvukey-1otb) and the optional Rumble 2 Flash keyboard pack (zvukey-uswj). Check both on a lower-memory iPhone using [the test plan](../ios/docs/testflight.md#try-rumble-and-gigaam-dev-in-build-19). Record results under zvukey-1un4 before considering a change to the default.
