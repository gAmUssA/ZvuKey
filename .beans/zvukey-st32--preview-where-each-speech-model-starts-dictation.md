---
# zvukey-st32
title: Preview where each speech model starts dictation
status: completed
type: feature
priority: normal
created_at: 2026-12-26T02:16:15Z
updated_at: 2026-12-26T02:26:27Z
parent: zvukey-3tgm
---

Show where each installed model starts a new dictation from the keyboard, before a user changes their selection. Preserve the current model, microphone, privacy and download safeguards.

- [x] Derive per-model guidance from existing state and show it in the picker.
- [x] Exercise session changes, eligibility, overrides and selection safeguards.
- [x] Verify the picker in the simulator and document the change.

## Summary of Changes

Added a read-only comparison of installed models under Dictation → Change model. A verified Dev copy, microphone availability, the warm session and selection locks affect the guidance. The extension, saved choices and audio paths are unchanged.

The new capture test failed on standard speech and Dev before the fix. The focused simulator run passed 39 checks with two optional model fixtures skipped. Opened the expanded picker in English and Russian and confirmed selection is disabled during verification. The physical mic checks remain in the build 13 checklist.
