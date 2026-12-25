---
# zvukey-9cb6
title: Keep the original word visible on narrow spelling reviews
status: completed
type: bug
priority: normal
created_at: 2026-12-22T00:02:33Z
updated_at: 2026-12-25T16:49:58Z
parent: zvukey-nfny
---

The 320-point review of карова displayed the original below the viewport in a build 6 simulator check for zvukey-shei.

- [x] Let choices use tighter spacing or a horizontal scroll area before the original moves below the fold.
- [x] Verify short and long words, light and dark appearances, compact and full heights and selection on iPhone.

## Summary of Changes

The full keyboard and compact bar now try regular and tighter spacing, then horizontal scrolling when choices are long. The original stays below the choices. Verified the 320-point review in English and Russian and added a geometry check for three short and three long alternatives. Selection, Apply, stale reviews and Undo passed on the iPhone simulator.
