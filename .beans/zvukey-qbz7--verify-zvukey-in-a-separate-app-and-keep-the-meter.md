---
# zvukey-qbz7
title: Verify ZvuKey in a separate app and keep the meter consistent
status: in-progress
type: task
priority: normal
created_at: 2026-12-19T16:32:54Z
updated_at: 2026-12-19T16:45:52Z
---

Check both phonetic keyboards in a real extension session, make recording feedback consistent during a handoff, and validate the fork against the inherited build and typing baseline.

- [x] Exercise both layouts, both space bars, gap, and rotation in an isolated simulator test app.
- [x] Use the keyboard meter while recording in the app and preserve idle animations.
- [ ] Verify the simulator suite, typing gates, diagnostics and unsigned phone build.
