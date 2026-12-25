---
# zvukey-i90k
title: Type English and Russian corner symbols with a downward flick
status: completed
type: feature
priority: normal
created_at: 2026-12-25T15:24:36Z
updated_at: 2026-12-25T19:51:22Z
parent: zvukey-3tgm
---

Build 12 TestFlight triage in zvukey-scbj. English QWERTY on iPhone currently types small corner hints on a hold. The existing downward flick path is for docked iPads. Russian needs its own symbol assignments.

- [x] Define English and Russian mappings, including ЙЦУКЕН, ЯШЕРТЫ and ЯВЕРТЫ. Preserve the separate transliteration hints, Russian alternate letters, number row and left or right placement.
- [x] Offer a short downward flick for the displayed hint. Retain the hold alternative, accents, capital letters and normal multi-letter swipe gestures.
- [x] Test diagonal movement, cancellation, the space boundary, split keys and VoiceOver. Compare English and Russian swipe and tap replays before and after.

## Summary of Changes

- Russian hints by position: `1`–`0` and `№`, then `@ # ₽ % & - ( ) : ; +`, then `" ' , . ! ? / … —`, on ЙЦУКЕН, ЯШЕРТЫ and ЯВЕРТЫ. English keeps its set. Транслит keeps its Cyrillic letter hints and gets no flicks.
- A pull of at least 20 pt that is steeper than about 30° off straight down types the hint. The key's pop-up shows it first. Pulling back, aside or past a swipe's distance types what build 12 did.
- English holds still offer the hint first. Russian holds are the same as build 12 for every letter, so е → ё and ь → ъ are untouched.
- Key flicks is now shown on iPhone, on by default, with the iPad's storage key. Off restores build 12. VoiceOver turns the pull off.
- A thumb that lands low on row 3 still slides onto space.
- `HintFlickTests` covers the mappings, angles, cancellation, rollover, capitals, split copies of G, the number row, the space boundary and VoiceOver. It compares ordinary taps, drifts and downward-starting swipes with flicks on and off.
- The English typing gate gave byte-identical output before and after. The swipe benchmarks run in the full suite.
- Not checked on a physical iPhone: whether 20 pt feels right, and how often a hurried tap drifts that far.
