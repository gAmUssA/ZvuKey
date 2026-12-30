---
# zvukey-43u2
title: Keep hidden dictation status out of the accessibility tree
status: completed
type: bug
priority: normal
created_at: 2026-12-30T04:52:36Z
updated_at: 2026-12-30T04:59:23Z
parent: zvukey-7gjd
---

During the early Done checks for zvukey-1lfg, the simulator showed one compact startup state while the accessibility tree contained the permission warning, both clocks and closed tray actions. The computed traversal included the same stale elements. XCTest also found Starting… while Full Access was off. This is simulator tree evidence, without an assertion about spoken VoiceOver.

- [x] Mount only the visible status and tray. Keep active actions, warm handoff, animations and bar height.
- [x] Verify local and app-assisted startup, the no-access warning, normal recording and switching menus. Check both languages and both keyboard sizes.
- [x] Run focused iPhone regressions and update the verification notes.

The compact bar renders the active tray and status with the existing transition curves. The waveform remains visible during capture, while Dictate only accepts a tap at rest or after an error. The lower keys leave the hierarchy while the grid of additional languages is open.

The PR release gates run against the resulting commit before merge, including both unsigned archives.

The two failed XCUITest scenarios passed after the change. Five cases then passed together in a disposable simulator harness covering startup, cancellation, permission off, recording and returning to the keys from More Languages. Russian computed traversal showed Запуск микрофона in place of the spinner’s numeric value, with no hidden permission prompt or timers. Both keyboard sizes accepted early Done on the local path and Cancel on the app-assisted path.

All 80 focused tests passed. Setup, starting, recording, transcribing, idle and failed states have regression assertions. The compact bar kept a height of 146 points at both 320 and 402 points wide, including all four menu states. Added the real-device spoken VoiceOver checks to the build 18 test plan.

## Summary of Changes

Removed hidden startup labels, timers, controls and closed menus from the compact accessibility tree. Gave the spinner a text representation and kept the waveform visible without a second start action while dictating. Verified the accessibility tree and target geometry on the simulator. Spoken VoiceOver still needs a phone.
