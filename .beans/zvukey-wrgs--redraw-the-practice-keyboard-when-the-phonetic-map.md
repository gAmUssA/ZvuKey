---
# zvukey-wrgs
title: Redraw the practice keyboard when the phonetic map changes
status: completed
type: bug
priority: normal
created_at: 2026-12-20T18:52:25Z
updated_at: 2026-12-25T16:49:52Z
parent: zvukey-q5ly
---

The Release simulator displayed ЯШЕРТЫ letters after selecting ЯВЕРТЫ in Try ZvuKey. VoiceOver and taps moved immediately. The separate keyboard extension rendered the selected layout correctly.

- [x] Reproduce the stale key plane after the map switch with a rendering regression test.
- [x] Make the displayed keyboard, touch targets and VoiceOver move together.
- [x] Check both map directions and Транслит in the simulator, and update the verification guide.

## Summary of Changes

The two maps use the same size and space label. Resetting a practice lesson now tells the existing view to refresh after the engine has rebuilt its keys. The extension and typing engine are unchanged.

A cached-layer test reproduced the stale letters before the fix and passed afterward. In the simulator the letter rows changed on ЯШЕРТЫ → ЯВЕРТЫ without a tap, then returned to the identical drawing on ЯШЕРТЫ. Both maps typed привет. In Транслит, the hint on h changed to ш after s and shchuka produced щука. The phone checklist covers the switch before typing.
