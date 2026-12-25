---
# jex-russian-euza
title: Switch between English, standard Russian and phonetic Russian
status: completed
type: feature
priority: normal
created_at: 2026-12-19T15:19:10Z
updated_at: 2026-12-25T16:49:45Z
parent: zvukey-jxzh
---

Keep all three layouts available together with independent switching.

- [x] Verify the system layout, map typing, locale and storage behavior and run a baseline.
- [x] Implement the layout, accents and language controls.
- [x] Test the actual keyboard, regression suite and documentation.

## Evidence

iOS 27.0 Settings and an isolated text field confirmed Russian – QWERTY with ЯШЕРТЫ. Both English baselines passed on 2,000 sentences at 4.05% noisy WER and 0.10% clean changes. No optional LSTM weights were installed.

## Summary of Changes

Added separate Russian phonetic typing with a ЯШЕРТЫ / ЯВЕРТЫ layout menu. Both maps share Russian spelling and dictation with ЙЦУКЕН. Verified the rendered keys and Settings on iPhone 17 Pro simulator. All 427 focused tests passed, including literal fields and long presses. Both 2,000-sentence replays and the real-thumb gate passed with 4.05% noisy WER and 0.10% clean changes.
