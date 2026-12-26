---
# zvukey-9h0x
title: Fix the medium bugs from the slop audit
status: completed
type: bug
priority: normal
created_at: 2026-12-26T20:00:06Z
updated_at: 2026-12-26T20:00:46Z
---

Fix the medium-severity bugs found by zvukey-j6m4.

- [x] Filler words leave stray marks and swallow line breaks
- [x] Cleared clips return and clips are lost between the app and keyboard
- [x] Cleanup waits past its budget while the model queue is busy
- [x] A keyboard model download can start before the old one's files are deleted
- [x] Backspace undos are exported as strip undos
- [x] Live dictation audio can reach the analyzer out of order
- [x] A cancelled 14-language model load is recorded as not on the Neural Engine (two findings)
- [x] Delete keeps repeating after a cancelled touch
- [x] The edge-of-key precision test can pass without checking anything
- [x] Review the 15 ms benchmark limit

## Summary of Changes

Ten findings are fixed. Five were reproduced with tests that fail on the old code. The two dictation loaders and the delete key were fixed from reading, since the unit tests cannot reach the keyboard extension or cancel a touch.

The 15 ms benchmark limit stays. Every recorded run measured about 2 ms, even on a very busy Mac.

The app and keyboard now reread the clipboard file before each change. Two changes within the same few milliseconds can still overwrite each other. A file lock was left out because iOS can end an app suspended while holding one in a shared container.
