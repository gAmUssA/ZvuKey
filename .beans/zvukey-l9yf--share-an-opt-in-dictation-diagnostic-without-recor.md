---
# zvukey-l9yf
title: Share an opt-in dictation diagnostic without recording content
status: completed
type: feature
priority: normal
created_at: 2026-12-27T01:09:01Z
updated_at: 2026-12-27T01:56:14Z
parent: zvukey-60c7
---

Give testers a bounded, local, clearable report for the latest attempt and an explicit way to share it.

- [x] Define permitted fields, lifetime and privacy exclusions. Verify schema and stale writes.
- [x] Capture the actual recognizer, fallback reason, timing and available keyboard memory where known.
- [x] Add bilingual controls and inspect the report. Verify opt-out, protected fields and Incognito.

## Summary of Changes

Added Keyboard diagnostics in English and Russian. Reporting is off by default. Only the latest eligible local result is kept. It expires after 24 hours. The keyboard measures Stop to result and samples its memory allowance at Stop. Clearing the report or withdrawing consent invalidates unfinished writes.

Verified consent changes, field identity, restricted fields, Incognito, relay exclusions, invalid and expired data and the exact plain text shared. In a disposable simulator a synthetic report rendered in Russian. Clearing it removed the measurements and sharing action. The amount of memory available during a real recording still needs an iPhone.
