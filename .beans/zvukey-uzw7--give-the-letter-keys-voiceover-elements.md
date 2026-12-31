---
# zvukey-uzw7
title: Give the letter keys VoiceOver elements
status: in-progress
type: bug
priority: high
created_at: 2026-12-25T20:17:32Z
updated_at: 2026-12-31T04:32:30Z
parent: zvukey-xm4d
---

Only the number pads have VoiceOver elements. The letters, 123 and symbol pages have none, so VoiceOver users can't type there or reach the keypad from a text field. Found during zvukey-cj7m.

- [x] Expose every key of each page with a label, traits and activation, in reading order.
- [ ] Check English and Russian, split and joined, with VoiceOver on a phone.

## Implementation and simulator evidence

The drawn plane exposes each letter, digit, symbol and control on demand. Rows cross the split gap. Mirrored pads retain one full pad at a time. The globe and microphone keep their own controls. Shift, Return, the Space language and transliteration update in place. The Actions rotor offers held characters, keyboard hints, Caps Lock and language changes. Expired, hidden, blocked and overlapping activations do nothing.

All eight focused keyboard tests and 17 shift tests passed. Three simulator UI tests used the actual app, including the numbers → keypad → letters journey and XCTest VoiceOver speech for English and Russian. Physical iPhone verification remains open. Check the ordinary typing field, both halves, ё and ъ, switching on Space, the number pad and Транслит with VoiceOver enabled.
