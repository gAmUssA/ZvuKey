---
# zvukey-2byw
title: Distinguish fresh and repeated English typing replays
status: todo
type: task
priority: low
created_at: 2026-12-24T08:38:58Z
updated_at: 2026-12-24T08:38:58Z
---

Both builds 9 and 10 gave the same 6,002 outputs, suggestion digests and metrics when compared on identical simulator state. On the first replay, 430 of 724 names retained their capitals. On later runs the number was 429. The single changed lowercase fixture was en-lower-159. Both neural settings on the warm simulator agreed, with the optional context model absent. Both builds passed the published gate.

- [ ] Reproduce the first and subsequent runs with one fixed neural setting and fresh disposable simulator copies. Keep both deterministic hashing flags enabled.
- [ ] Isolate the source of the casing and first-prefix digest variation without using personal text. Check the synthetic Anna fixture and platform spell checking.
- [ ] Document the required simulator state for comparisons. Preserve the existing tests and thresholds.
