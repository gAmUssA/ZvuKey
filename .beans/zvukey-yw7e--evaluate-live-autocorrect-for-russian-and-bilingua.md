---
# zvukey-yw7e
title: Evaluate live autocorrect for Russian and bilingual typing
status: todo
type: task
priority: deferred
created_at: 2026-12-30T03:40:06Z
updated_at: 2026-12-31T17:54:36Z
parent: zvukey-qyc1
---

Follow up on [Hex #4351](https://github.com/anomalyco/hex/pull/4351) after the build 18 review (zvukey-tuyg). Its recorded sample improved before space but worsened after space (1.76% to 1.90% wrong). Leave live correction disabled until the measurements justify it.

- [ ] Establish a license-compatible Russian tap model, an on-device memory budget and a tap evaluation set. Keep ru-swipe.hextm limited to gestures.
- [ ] Compare live and final word accuracy, changes to clean words, latency and peak memory on Russian, English and mixed text with and without the optional neural LM. Set both deterministic hashing variables. Keep the German baseline in zvukey-agrx.
- [ ] Cover ЙЦУКЕН, both phonetic layouts, transliteration, punctuation, undo on Backspace, names and direct taps. Keep passwords, usernames, email, codes, cards and Incognito isolated.
- [ ] If the measured tradeoff is acceptable, prototype an opt-in Labs switch with an immediate way to recover the literal letters. Use synthetic fixtures and keep text out of diagnostics.
