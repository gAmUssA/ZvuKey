---
# zvukey-j8d7
title: Simplify navigation and show the active speech model in Settings
status: completed
type: task
priority: normal
created_at: 2026-12-25T15:24:36Z
updated_at: 2026-12-25T19:36:58Z
parent: zvukey-3tgm
---

Build 12 TestFlight triage in zvukey-scbj. The current Dictation page separates language, GigaAM selection, the standard model, keyboard copies and experimental options. Testers have trouble seeing how these choices relate.

- [x] Review common tasks in Keyboard and Dictation and make the active model and where it runs visible before opening subpages. Keep everyday choices easy to reach.
- [x] Group optional downloads, advanced settings and experiments while preserving access to privacy, permissions and fallback explanations.
- [x] Validate returning to a previous model, setup for a new tester and upgrades with existing preferences in English and Russian. Coordinate with the separate model picker issue.

## Summary of Changes

- Home shows the active speech model and where it runs under Dictation.
- Dictation starts with the model in use, the keyboard's engine and a Change model menu of the installed models. Returning to a previous GigaAM model takes two taps and no download.
- Style and language, formatting and the microphone come next. Downloads are under Models and downloads, Compact Ultra under Experiments.
- Keyboard keeps layout and typing first. Cursor speed, long-press delay, swear words and Switch for passwords moved to Advanced.
- Every row and storage key from build 12 is still there. `SpeechModelSummaryTests` reads build 12 preferences without changing them, and names an engine only when the keyboard can use it.
- English and Russian screens checked for a new tester (no model yet), a selected GigaAM Dev, a load in progress and the standard models. The rows on both pages that had no Russian text now do.
- Not checked on a phone: the upgrade from TestFlight build 12 itself. It is on the build 13 device checklist.
