---
# zvukey-2byw
title: Distinguish fresh and repeated English typing replays
status: todo
type: task
priority: low
created_at: 2026-12-24T08:38:58Z
updated_at: 2027-01-02T14:47:39Z
parent: zvukey-hjnx
---

Both builds 9 and 10 gave the same 6,002 outputs, suggestion digests and metrics when compared on identical simulator state. On the first replay, 430 of 724 names retained their capitals. On later runs the number was 429. The single changed lowercase fixture was en-lower-159. Both neural settings on the warm simulator agreed, with the optional context model absent. Both builds passed the published gate.

- [ ] Reproduce the first and subsequent runs with one fixed neural setting and fresh disposable simulator copies. Keep both deterministic hashing flags enabled.
- [ ] Isolate the source of the casing and first-prefix digest variation without using personal text. Check the synthetic Anna fixture and platform spell checking.
- [ ] Document the required simulator state for comparisons. Preserve the existing tests and thresholds.

## Build 11 observations

Ran nine English suggestion checks on two disposable iPhone 17 simulators running iOS 27.0 with both deterministic hashing flags set to 1. The first simulator had already run the full suite. The second ran only the suggestion check. The same compiled test binary and inputs were used throughout.

The first two isolated runs on the second simulator matched the fresh build 9 and build 10 suggestion reports exactly. The third differed after one and three letters. On the first simulator, the ordered suggestions after three letters varied between isolated runs. The report covers candidate text, order and automatic replacement flags. It cannot say which field changed.

The correct word appeared in the first three suggestions 5,882 of 13,870 times after one letter, 7,073 of 13,069 after two, 6,710 of 10,760 after three and 2,380 of 11,870 for next words. All nine runs had identical hit counts. The full release replay had the same 6,002 typing outputs and quality metrics as the public source. Extend the investigation to third-letter suggestions. Keep the exact comparison and use only synthetic inputs.

## Build 17 comparison

The English 2,000-sentence replay on ae750556 and c7dbfa82 produced identical inputs, outputs, suggestion reports and scores for matching simulator states. Fresh runs retained 430/724 names and later runs retained 429. A second repeat on c7dbfa82 matched the first repeat byte for byte. Both deterministic hashing variables were set. The optional neural model was absent.

The separate optimized autocorrect benchmark also showed changing suggestion digests. Ten serial runs on iPhone 17e simulators kept 1,036/1,050 first choices, 1,040/1,050 top-three hits, 80/80 retypes and zero false changes in 1,050 clean cases. English swipe and all four Russian swipe result digests matched across those runs.

To locate the variation, used temporary test-only copies of the same benchmark with one disposable simulator per revision and the optional model flag fixed at zero. Four runs per revision recorded the benchmark's synthetic output arrays. All 1,050 inserted strings matched in all eight runs. Eight early tokens varied only in completion alternatives after the first candidate (could, everyone, keyboard, tomorrow, nothing, through, compile and several). The benchmark uses SystemTextChecker. This does not explain the separate name capitalization case. No temporary probe or output files are in Git.
