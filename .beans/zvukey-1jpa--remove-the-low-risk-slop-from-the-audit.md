---
# zvukey-1jpa
title: Remove the low-risk slop from the audit
status: completed
type: task
priority: normal
created_at: 2026-12-26T20:50:13Z
updated_at: 2026-12-26T20:50:13Z
---

Remove the findings marked removable and low risk in zvukey-j6m4 without changing behavior.

- [x] Remove the findings
- [x] Run every test suite and the Release build
- [x] Record what was left and why

## Summary of Changes

About 3,500 lines removed and 1,000 added. Full suite: 1,773 passed, 43 skipped, 0 failed. Research tests: 25 passed.

Left alone, on purpose:

- **Visible change:** three hand-built settings rows (vocabulary, GigaAM, word lists). The shared row is taller, so swapping it in would change how they look.
- **Nothing saved:** the accent-symbol filter, the learned-words decoder, three Hangul helpers, the split-layout defaults, the strip's touch-band height, the iPad key widths and a swipe-cost parameter. The changes would add as many lines as they remove.
- **Would make tests longer or weaker:** `letterRows` (19 test lines change to save 3), `KeyboardsOnScreen.count` (two assertions depend on it), `Mode.punctuation`, and the prefix index's `byteCount`, which guards keyboard memory.
- **Not worth the risk:** the Russian lexicon reader. Its tests need a grammar setup this Mac lacks.
- **Already gone:** five test findings were handled in #32. The second safe-array helper needed no change once the first was removed.

Two old formats were removed after checking that only Hex builds from before the fork wrote them.
