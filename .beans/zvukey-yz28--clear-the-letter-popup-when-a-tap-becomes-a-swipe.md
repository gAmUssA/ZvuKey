---
# zvukey-yz28
title: Clear the letter popup when a tap becomes a swipe
status: completed
type: bug
priority: normal
created_at: 2026-12-20T07:03:22Z
updated_at: 2026-12-25T16:49:50Z
parent: zvukey-vybv
---

While checking zvukey-9x6n in the app, a screenshot showed a stray д popup and pressed key during the школа swipe. A sliding letter never landed as a tap. Hide its callout as soon as the gesture becomes a swipe. Preserve the usual brief popup after an ordinary tap.

- [x] Reproduce the popup in a deterministic full-view test
- [x] Clear the popup at the start of a stroke and preserve the timing of regular taps
- [x] Check the rendered trail, iPhone tests and privacy gates

## Summary of Changes

The full keyboard dismisses its letter popup immediately when a touch turns into a swipe. Regular taps still keep it for 45 ms. Before the fix, the new test caught character d lingering in the middle of a transliteration stroke. The same test passed after the fix, and the rendered школа preview and trail were unobstructed. With strict Swift checks, 417 keyboard tests passed and one optional neural-model test skipped. The swipe rankings were unchanged. Source and binary privacy checks passed.
