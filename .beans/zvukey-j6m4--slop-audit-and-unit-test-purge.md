---
# zvukey-j6m4
title: Slop audit and unit test purge
status: in-progress
type: task
created_at: 2026-12-26T03:50:16Z
updated_at: 2026-12-26T03:50:16Z
---

Two-part quality audit.

## Part 1 — slop audit (report only)
- [ ] Build slop catalog from web examples
- [ ] Read every source and test file against the catalog
- [ ] Adversarially verify each finding (configs, entry points, scripts, dynamic loading, forks)
- [ ] Merge duplicates, report types, locations, removable lines, risk, real bugs

## Part 2 — unit test purge (one PR)
- [ ] Baseline: suite time, flake rate over 10 runs (no hosted CI exists on origin)
- [ ] Find good tests from 30 days of PR and local agent failures
- [ ] Classify remaining tests keep/trim/delete
- [ ] Open one PR with before/after numbers
