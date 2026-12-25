---
# zvukey-7eb2
title: Restore Cyrillic phonetic keys and let typists choose control placement
status: completed
type: bug
priority: normal
created_at: 2026-12-20T17:44:13Z
updated_at: 2026-12-25T16:49:52Z
parent: zvukey-q5ly
---

Compare the released iPhone phonetic maps against their pre-transliteration behavior. Keep each mapping, swipe and transliteration distinct. Make the dictation control and hints comfortable for left-handed users.

- [x] Reproduce the display problem and trace both keyboard layouts and placement paths.
- [x] Restore the phonetic presentation and adjust affected lessons and help.
- [x] Save placement preferences in Keyboard settings and apply them in the extension and practice.
- [x] Verify mappings, gesture behavior, saved settings and placement with tests and simulator views.
- [x] Document results and verify the code delivery.

## Branch check

The public main branch still drew a hexagon where the installed beta has a waveform. Reuse the existing ZvuKey waveform, active/off states and tests from local commit 7b6f8850. Leave account details, build identity, signing and release records local.

## Summary of Changes

- Restored Cyrillic faces, Shift and practice on ЯШЕРТЫ and ЯВЕРТЫ. Транслит keeps its changing output hints.
- Added independent choices for the dictation key, corner hints and word suggestions under Keyboard → Full → Placement. Existing dictation preferences survive. The default strip keeps its previous order.
- Reproduced the regression in four tests before changing the keys. The focused checks passed, including all twelve placement combinations, suggestion taps and protected typing. A separate simulator app received привет щука with each phonetic variant and Транслит while Full Access was off.
- Verified that the best suggestion and the waveform can be on opposite sides in split mode. Checked the long-press action, English and Russian settings, source and binary privacy audits. See ios/docs/verification.md for device checks.

The live beta still uses the earlier labels. At the next TestFlight rollout, refresh both language demos and the sharing preview on the product site with the shipping keyboard.
