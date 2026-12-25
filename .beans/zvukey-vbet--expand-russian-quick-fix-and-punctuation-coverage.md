---
# zvukey-vbet
title: Expand Russian Quick Fix and punctuation coverage
status: completed
type: feature
priority: normal
created_at: 2026-12-24T07:15:20Z
updated_at: 2026-12-25T16:50:09Z
parent: zvukey-hn6j
---

Improve the built-in rules and the optional grammar and punctuation packs using reproducible examples from keyboard use in other apps.

- [x] Turn reported errors into synthetic regression cases covering agreement, case endings, punctuation, sentence fragments and mixed technical terms.
- [x] Check correct messages as negative controls. Compare basic and downloaded checks against the existing chat and formal suites.
- [x] Verify preview, apply, cancellation and undo in the keyboard. Preserve offline checks and leave already-correct messages alone.

## Reproduction

The unchanged checker failed 28 agreement and case assertions, 10 punctuation comparisons and 8 dictation comparisons in the first synthetic chat tests. Correct and ambiguous controls stayed intact. The keyboard preview reproduced a missing suggestion for «после работа» and an incomplete correction for «вчера дети гулял в парк». All samples are synthetic.

## Evidence

On the iPhone simulator, 85 focused tests passed with both optional packs. The fixed set of 257 errors went from 138 to 163 accepted built-in corrections and from 205 to 213 with Proofbird. All 384 controls were unchanged and both paths matched their own results on all 376 chat variants. Dictation punctuation went from 7 to 11 of 12 without a pack and from 10 to 12 with RUPunct, leaving 199 controls unchanged. The scores measure regression coverage on these examples.

The keyboard tests exercised both toolbar placements, a selection surrounded by other text, dismissal, a stale preview, applying a change and undoing it. Rechecked the new cases with normal and constrained memory and a damaged punctuation pack. No live audio or personal text was used.

## Summary of Changes

Quick Fix now handles more verb agreements, short case phrases and counts. Dictation uses the shared comma rules and recognizes short direct questions without changing the spoken words. The grammar pack can inflect a direct object with one time expression before loading the larger tagger. The pack format, protection checks and settings are unchanged. Added keyboard and pack regression tests, strengthened the existing comparison thresholds and updated the iPhone guide.
