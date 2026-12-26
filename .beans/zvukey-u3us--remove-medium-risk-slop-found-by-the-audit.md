---
# zvukey-u3us
title: Remove medium-risk slop found by the audit
status: completed
type: task
priority: normal
created_at: 2026-12-26T21:36:34Z
updated_at: 2026-12-26T22:13:58Z
---

Remove the findings from zvukey-j6m4 marked removable at medium risk, without changing behavior.

- [x] Remove dead code and its tests
- [x] Share duplicated code where it saves lines
- [x] Run the full checks
- [x] Record what was left alone and why

## Summary of Changes

About 5,400 lines removed and 1,400 added. Full suite: 1,761 passed, 41 skipped, 0 failed. Research tests: 25 passed. Typing gate, all seven languages: every typed result is byte-identical to `main`. English, Spanish, French and Polish pass. German, Italian and Norwegian fail their limits on `main` too, with the same numbers. German is tracked in zvukey-agrx.

Left alone:

- **Needs the owner's decision:** the App Store tag step in `ci_post_clone.sh`, the one-time typing-log switch-off, and readers for old saved settings and files (translation key, Bluetooth switch, emoji switch, touch-learning version 2, old typing journal, old bridge snapshots).
- **Little or nothing saved:** about 25 small repeats in the app, keyboard and scripts, each worth ten lines or fewer, where sharing adds as much code as it removes or touches per-keystroke loops.
- **Test setup:** about 15 repeats that save 5 to 20 lines each but rewrite tests shared with upstream Hex, or the wiring of the typing gate.
- **Useful after all:** two tests of the typing-replay scoring helpers, because nothing else checks that benchmark's scoring, and the test that a failed audio release is reported, because its copy no longer exists.
