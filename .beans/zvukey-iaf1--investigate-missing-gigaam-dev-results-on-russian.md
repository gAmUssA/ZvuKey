---
# zvukey-iaf1
title: Investigate missing GigaAM Dev results on Russian-voiced English
status: todo
type: bug
priority: normal
created_at: 2026-12-24T23:39:07Z
updated_at: 2026-12-25T16:50:17Z
parent: zvukey-60c7
---

In the PR 22 comparison (zvukey-rohv), the keyboard Dev recognizer returned GigaAMError.noSpeech on 55 of 180 nonempty English WAVs read by the synthetic Milena voice. The same 55 failed with the ordinary and the opt-in project. Of the 125 transcripts, 110 contained Cyrillic and 9 matched the English sentence after formatting. Accuracy with actual speakers still needs measurement.

- [ ] Reproduce with the 36 request and 144 varied cases from the English review corpus. Feed mono 16 kHz PCM16 into the keyboard-dev decoder in an isolated process.
- [ ] Separate no text from a low-confidence transcript, verify local handoff or retry affordances, and keep all caller privacy checks.
- [ ] Check a real device with consenting speakers and English-only, mixed Russian/English and silence controls. Retain aggregate outcomes only.
