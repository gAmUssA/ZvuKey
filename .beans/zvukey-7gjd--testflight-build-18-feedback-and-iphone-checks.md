---
# zvukey-7gjd
title: TestFlight build 18 — Feedback and iPhone checks
status: draft
type: milestone
priority: normal
created_at: 2026-12-28T23:06:43Z
updated_at: 2026-12-28T23:06:43Z
---

Use feedback from [build 17](../ios/docs/testflight.md#upgrade-from-build-16-to-build-17) to choose the next changes. Build 18 is a provisional target. Keep TestFlight delivery separate from a first App Store submission (zvukey-o3yw).

- [ ] Check the update over build 16 on a phone. Verify saved layouts, installed models, report consent, Fix Layout preview and Undo, Russian autocorrect and Quick Fix in another app.
- [ ] Verify Model files and keyboard copy removal on an iPhone with spoken VoiceOver. Check English and Russian keys on both halves, including ё and ъ (zvukey-uzw7).
- [ ] Use the guided dictation test in Notes on an older iPhone. Compare the first and second attempt only when the recognizer, fallback reason and location match. Record any fallback, memory and time after Stop. Keep recordings and private text out of the report.
- [ ] Run the release checks on the selected changes. Verify the processed build, both What to Test translations and each tester group before closing this milestone.

Track the optional Compact Ultra comparison (zvukey-78f7) separately from smaller models in the app (zvukey-3sef). Retain the current dictation default while device results are pending.
