---
# zvukey-agrx
title: Restore a passing German accent replay before adopting Hex umlaut fixes
status: todo
type: bug
priority: normal
created_at: 2026-12-20T19:26:18Z
updated_at: 2026-12-25T16:50:19Z
parent: zvukey-x0ts
---

Baseline bc414933 on a fresh iPhone 17 simulator with iOS 27.0 and no optional LM. The German deterministic typing gate passed both critical examples, with 6.23% noisy word error and 0.12% correct words changed. It restored 0/52 unambiguous accents against the 85% threshold. The simulator also reported a missing German lexicon. Establish whether this depends on simulator dictionaries or on the decoder before porting Hex f91d4d91 (#3713). Keep the ceiling intact.

- [ ] Repeat the unmodified German gate with available German language assets and both deterministic hashing flags.
- [ ] Compare the German dictionary and decoder paths with the held-out accent supplement. Cover the cause with a regression test.
- [ ] Re-evaluate the upstream digraph fix with an accurate baseline, including words that must remain literal.

## Reproduction detail

The German accent map in `ios/benchmark/typing/accent-keys.json` exercises only ss → ß. For example, the reference größer becomes grösser on the unmodified replay. The Hex candidate handles ae/oe/ue → ä/ö/ü, so it would not fix these failures. The missing dictionary log is an observation, not a proven cause. Check the handling of deliberate Swiss spelling before considering any change.
