---
# zvukey-l4ip
title: Adopt strict Swift and Python diagnostics across inherited sources
status: todo
type: task
priority: normal
created_at: 2026-12-19T16:23:54Z
updated_at: 2026-12-25T17:30:01Z
parent: zvukey-x0ts
---

On the upstream iOS tree at a665894a, default SwiftLint reported 6,814 findings. Pyright found 31 in the two vocabulary conversion scripts with dependencies resolved. These tools had no project configuration or CI gate. Keep comparing changes with that baseline during adoption.

- [ ] Establish project configurations in a dedicated change with all modules resolved.
- [ ] Fix existing findings in small groups by rule and verify each group.
- [ ] Enable CI enforcement when the tree checks cleanly.

## Baseline follow-up

All seven changed Python files now pass Pyright with the converter dependencies installed. A small synthetic TFLite and trie input produced the same JXLM bytes as the upstream converter. No real language pack was used. Xcode compiled the app, keyboard, widget and tests with Swift warnings as errors. The remaining setup and inherited SwiftLint work stay separate.

## TestFlight integration baseline

Compared 60017966 with eb9b2214 on 25 December 2026. The nine added Swift files pass strict SwiftLint and SwiftFormat. In the 18 modified files, SwiftLint reports 378 findings instead of 382, with no increase in the count for any file and rule. SwiftFormat reports 722 edits instead of 730. The totals hide two increases in cyclomatic complexity. KeyboardParakeet.warmUp went from 31 to 37 and KeyboardLocalDictation.finishRecording from 23 to 24. Cover these branches in the incremental cleanup.

The optional Compact Ultra build emitted 18 warnings from the local FluidAudio 0.18.5 package. All 18 locations and the five lines on either side match the pinned sources at 84f3724a. The diagnostics include a pointer lifetime warning in CoherePipeline and a nonexhaustive switch in ANEMemoryUtils. Recheck the warnings when evaluating the next upstream version. Preserve the package integrity check and keep ZvuKey warnings fatal during verification.
