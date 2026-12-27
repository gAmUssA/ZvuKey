---
# zvukey-60c7
title: TestFlight build 15 — Dictation on older iPhones
status: in-progress
type: milestone
priority: normal
created_at: 2026-12-25T16:50:17Z
updated_at: 2026-12-27T02:05:06Z
---

ZvuKey 1.0.0 (15) prepares one-message English dictation, recovery after empty GigaAM Dev results and opt-in diagnostic reports. Model defaults remain unchanged.

- [ ] Record the build 12 Compact Ultra keyboard results separately from the 110M app study. Use hardware evidence to decide which changes to include.
- [ ] Confirm build 15 is available to the intended TestFlight groups before closing this milestone.

## Build 15 scope

- [x] Offer English for one keyboard recording and preserve all saved choices.
- [x] Offer a fresh English recording if a local Dev attempt with audible speech produced no text. Keep silence and cancellations quiet.
- [x] Show the latest local dictation outcome and timing only with permission. Keep audio and text out of the report.
- [ ] Test the shared contracts, keyboard UI and settings, then sign and distribute the verified build. Keep model trials opt-in.

## Distribution

- [ ] Verify the Compact Ultra configuration with a fresh simulator and record the tested main commit.
- [ ] Check the signed app, keyboard, widget, symbols and IPA before upload.
- [ ] Confirm Apple links the same IPA to 1.0.0 (15) and read back both languages of the tester notes.
- [ ] Confirm both existing groups, notifications and the public invitation with its 1,000-person limit.

## Before distribution

- The clean public simulator passed 1,799 tests with 22 conditional skips. A separate optimized run with pinned local speech fixtures passed 19 of 19 tests. See zvukey-iaf1 for aggregate results.
- The Compact Ultra project passed 247 focused checks on a separate fresh simulator, including verifying the optional asset. It remains opt-in.
- English typing output, all four suggestion tables and quality metrics matched the main baseline in both deterministic replays. Both ran without the optional typing model. The real-thumb checks passed.
- Checked English and Russian menus, retry and dismissal, the opt-in diagnostics screen and report removal. The tracker for one intermittent system-dictionary result is zvukey-fdkq. No microphone, Bluetooth or physical iPhone tests have been run for this build.
