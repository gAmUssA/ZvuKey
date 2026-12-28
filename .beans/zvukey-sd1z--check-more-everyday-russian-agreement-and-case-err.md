---
# zvukey-sd1z
title: Check more everyday Russian agreement and case errors offline
status: completed
type: feature
priority: normal
created_at: 2026-12-28T07:11:02Z
updated_at: 2026-12-28T07:55:11Z
parent: zvukey-bl0x
---

Expand manual Quick Fix with and without the optional grammar pack. Keep ambiguous and already correct sentences literal.

- [x] Establish the baseline and add new error cases with independent clean controls.
- [x] Extend local corrections and test actual Quick Fix requests, including chat variants.
- [x] Repeat the original comparisons with and without the pack. Require no new false edits and no loss of correct fixes.

## Before the expansion

On the iPhone 17e simulator the original 641 fixtures produced 163 exact and 3 other edits with built-in checks, 213 exact and 5 other edits with Proofbird. Neither touched any of the 384 controls. Saved the accepted case indices outside Git for a per-case comparison. New tests reproduced missing agreement, tense and case changes in the offline checker and through the manual keyboard preview.

## Summary of Changes

Manual Quick Fix now checks common past and present predicates, short participles, objects, counts, prepositions and clauses. It keeps lowercase chat style and separates a plain draft from a previous sentence. Added practice examples, ambiguity controls, real-pack checks and a keyboard session preview, Apply and Undo test. No change to automatic dictation review.

On the iPhone 17e simulator the final focused run passed 45 XCTest and 33 Swift Testing tests. The 641 synthetic prompts yielded 218 exact fixes with 2 other edits offline, 239 with 3 other edits using the installed Proofbird pack. No earlier exact match was lost or new non-reference edit added in the per-prompt comparison. Both paths kept all 384 clean inputs and matched the 376 chat pairs. RUPunct kept all 199 controls. These are development fixtures, not a prediction for new messages.
