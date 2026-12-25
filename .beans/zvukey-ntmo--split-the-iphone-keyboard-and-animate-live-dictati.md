---
# zvukey-ntmo
title: Split the iPhone keyboard and animate live dictation levels
status: completed
type: feature
priority: normal
created_at: 2026-12-19T15:42:04Z
updated_at: 2026-12-25T16:49:45Z
parent: zvukey-jxzh
---

Use the supplied landscape reference with Russian, phonetic and English layouts.

- [x] Adapt split geometry to landscape and expose the setting.
- [x] Drive the recording strip from audio levels with accessible controls.
- [x] Verify switching, hit targets, motion and privacy with synthetic fixtures.

## Summary of Changes

Added opt-in landscape thumb groups, independent space bars and a live level meter shared by the full keyboard and dictation bar. Tested numeric and URL fields, both phonetic maps, swipes, dark mode, mirrored controls, motion reduction and lifecycle. The simulator demo uses synthetic levels. The privacy source audit and deterministic English typing gate passed.
