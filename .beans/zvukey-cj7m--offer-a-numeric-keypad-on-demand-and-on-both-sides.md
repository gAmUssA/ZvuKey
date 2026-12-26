---
# zvukey-cj7m
title: Offer a numeric keypad on demand and on both sides when split
status: in-progress
type: feature
priority: normal
created_at: 2026-12-25T15:24:36Z
updated_at: 2026-12-26T04:13:36Z
parent: zvukey-x0ts
---

Build 12 TestFlight triage in zvukey-scbj. A numeric field on an upright unfolded Duo currently gets a right-side keypad. The joined keyboard centers it but also joins letters. The 123 layer in ordinary fields is a different layout.

- [x] Offer a way to show the keypad from an ordinary text field and return to the previous layout. Preserve numeric and decimal field behavior, sensitive-field restrictions and mode changes across apps.
- [x] In wide split mode, evaluate an optional complete keypad on each side with familiar digit order on both. Preserve centered and compact configurations, the locale separator, delete repeat, globe access and safe areas.
- [ ] Verify taps, simultaneous touches, resizing, fold transitions, VoiceOver order and accidental duplicates on a wide device. Cover both ordinary and numeric fields.

## Progress, 2026-12-25

- The 123 and #+= pages of text and web search fields have a keypad key. The pad adds delete, space, a hyphen and return. ABC goes back to the same letters. It is a page of the keyboard, so the field and its restrictions don't change, and another field starts on its own page.
- Keypad on both sides (Duo only, off by default) draws a whole pad in each half of the split keyboard, for number fields and the keypad key alike. Both use phone order. Other postures keep one pad.
- `KeypadTests` covers typing, the return to letters, field changes, moving fingers, two pads in both widths, the globe, simultaneous copies of a digit, folding with a finger down, delete and VoiceOver order. `KeypadRenderTests` checks that only the pressed copy greys.
- The folded Duo was checked in a running app. The unfolded one was only drawn by the tests, because simctl can't unfold the simulator.
- Item 3 stays open for a physical Duo: folding mid-press, both thumbs at once, and VoiceOver by ear. VoiceOver still can't reach the pad from the letters, whose keys it can't read.

## Phone follow-up

The keypad shipped in build 13. Keep the device checks open for the next typing reliability build.

- [ ] Check split typing in both English and Russian on a phone.
