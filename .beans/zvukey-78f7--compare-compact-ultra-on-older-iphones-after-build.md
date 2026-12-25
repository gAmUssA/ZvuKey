---
# zvukey-78f7
title: Compare Compact Ultra on older iPhones after build 12
status: todo
type: task
priority: normal
created_at: 2026-12-25T01:07:15Z
updated_at: 2026-12-25T16:50:17Z
parent: zvukey-60c7
---

Keep the device results for [the build 12 trial](../ios/docs/compact-ultra.md) separate from the 110M app decoder study in zvukey-3sef. Only the Compact Ultra label beside Undo confirms the experimental keyboard decoder. The simulator cannot establish the keyboard memory limit, Neural Engine use or stability on hardware. See zvukey-mu4u and the initial PR #22 assessment in zvukey-rohv.

- [ ] Collect TestFlight observations from an eligible older phone and a higher-memory control, ideally a 12 Pro or 13 Pro family device and one that can run regular Ultra. Record iOS and build, keyboard memory limit when available, active recognizer, time from Stop to first and second insertions and any fallback or restart. Exclude personal text, tester identifiers and audio.
- [ ] Compare the same short turns with the switch off and on. Cover 4.8 and 5.1 seconds, language changes, Russian-accented English, a cancelled turn, repeated typing and swiping, and the 90-second cutoff.
- [ ] Compare missed or repeated words, wrong alphabets and successful insertions by actual recognizer. Record whether the experiment fits and remains usable on older hardware before changing defaults or recommending a merge of #22.
