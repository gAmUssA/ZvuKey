---
# zvukey-kk5v
title: Keep the globe and microphone clear when switching to ZvuKey
status: completed
type: bug
priority: normal
created_at: 2026-12-20T07:38:01Z
updated_at: 2026-12-25T16:49:50Z
parent: zvukey-vybv
---

On the iPhone Duo simulator, opening ZvuKey from the globe menu lays out a full-width bottom row underneath the system globe and microphone. Reopening the field clears it. Reproduce with the Russian swipe layouts, correct the layout during a keyboard switch, and verify swiping and the bottom row on both keyboard widths.

- [x] Measure the keyboard when focusing an editor and when switching from the globe menu.
- [x] Reproduce the overlap and a misread Russian gesture, then verify the corrected layout.
- [x] Check the system buttons, Return, 123 and a swipe in a separate app on the iOS 27.1 simulator.

## Summary of Changes

On the upright Duo cover, the full keyboard accounts for the side controls when iOS provides the globe. The input view measured 346 pt on focus and about 439 pt on a switch. Both now give the keys the same screen coordinates. A regression test caught both misplaced keys, both unwanted touch targets and a swipe for школа becoming длс. It passed after the fix along with 102 other layout and emoji tests. The simulator editor accepted я, a line break and 1 on successive inputs with Full Access off. The system buttons stayed clear. No physical Duo was used.
