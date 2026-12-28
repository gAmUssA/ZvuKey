---
# zvukey-30dq
title: Fix the wrong English or Russian keyboard layout in Quick Fix
status: completed
type: feature
priority: high
created_at: 2026-12-28T07:11:02Z
updated_at: 2026-12-28T07:24:56Z
parent: zvukey-bl0x
---

Map the letters of a selection or last sentence by key position. Users choose the map and see the proposed edit. Keep the existing protected-field and stale-edit checks.

- [x] Cover both directions on ЙЦУКЕН, ЯШЕРТЫ and ЯВЕРТЫ without ambiguous partial edits.
- [x] Offer manual preview, back, apply and undo in both keyboard sizes.
- [x] Verify in English and Russian and document the phone checks.

## Summary of Changes

Quick Fix now offers reversible key positions for the three Russian layouts in the manual panel. Mixed scripts, unsupported letters, protected fields, Incognito and dictation reviews stay out. Practice examples and the keyboard guide show how to switch between the mapping and the original grammar result.

All 53 focused tests passed on an iPhone 17e simulator, including inspection of both panel sizes in English, Russian and Simplified Chinese. Checked host changes, switching maps, cancellation, Apply and Undo.
