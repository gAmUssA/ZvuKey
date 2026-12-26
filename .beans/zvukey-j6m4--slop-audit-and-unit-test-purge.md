---
# zvukey-j6m4
title: Slop audit and unit test purge
status: completed
type: task
created_at: 2026-12-26T03:50:16Z
updated_at: 2026-12-26T03:50:16Z
---

Two-part quality audit.

## Part 1 — slop audit (report only)
- [x] Build slop catalog from web examples
- [x] Read every source and test file against the catalog
- [x] Adversarially verify each finding (configs, entry points, scripts, dynamic loading, forks)
- [x] Merge duplicates, report types, locations, removable lines, risk, real bugs

## Part 2 — unit test purge (one PR)
- [x] Baseline: suite time, flake rate over 10 runs (no hosted CI exists on origin)
- [x] Find good tests from 30 days of PR and local agent failures
- [x] Classify remaining tests keep/trim/delete
- [x] Open one PR with before/after numbers

## Summary of Changes

- Part 1 covered 583 files. It confirmed 744 findings (about 7,137 removable lines), left 53 undecided and found 135 real bugs by reading. No product code changed. The full list was given to the owner as a report.
- Part 2 removed about 20 Swift tests and two Python test files that checked only their own copies. Tests that caught real bugs stay.
- Five paired full runs: median 259 s before, 215 s after. The branch passed 10 of 10 runs, with no flakes. The baseline also passed 10 of 10.
- The savings come from shorter fixed waits and parallel Russian swipe decoding. Benchmarks keep every case and threshold in the default run.
