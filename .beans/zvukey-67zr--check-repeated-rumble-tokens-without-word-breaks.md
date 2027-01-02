---
# zvukey-67zr
title: Check repeated Rumble tokens without word breaks
status: todo
type: task
priority: low
created_at: 2026-12-31T04:05:09Z
updated_at: 2027-01-02T01:36:36Z
parent: zvukey-4gyr
---

A patch review raised a possible decoder loop that would never introduce a space or punctuation. No such transcript was observed in the 1,462 synthetic inputs for build 19.

- [ ] Exercise RumbleVocabulary.decode with an end token after a long run of a single nonspacing piece, such as twelve copies of a. Compare this with the existing word-loop guard.
- [ ] Check legitimate spellings, numbers, emphasis and Russian and English repetitions before deciding on a threshold.
- [ ] If reproducible, bound the loop and rerun the RU and EN synthetic replays with the pinned keyboard pack. Verify that no partial text reaches the caller.
