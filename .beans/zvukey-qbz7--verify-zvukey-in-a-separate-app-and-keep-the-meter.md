---
# zvukey-qbz7
title: Verify ZvuKey in a separate app and keep the meter consistent
status: completed
type: task
priority: normal
created_at: 2026-12-19T16:32:54Z
updated_at: 2026-12-25T16:49:45Z
parent: zvukey-jxzh
---

Check both phonetic keyboards in a real extension session, make recording feedback consistent during a handoff, and validate the fork against the inherited build and typing baseline.

- [x] Exercise both layouts, both space bars, gap, and rotation in an isolated simulator test app.
- [x] Use the keyboard meter while recording in the app and preserve idle animations.
- [x] Verify the simulator suite, typing gates, diagnostics and unsigned phone build.

## Summary of Changes

Verified live level feedback during host handoff, both phonetic maps in an external simulator test field and the Full Access prompt. The simulator suite passed with 1,473 passes and 16 optional skips. Both English typing replays passed. Built the unsigned arm64 app with Swift warnings as errors, verified the bundle and confirmed model and extension isolation.
