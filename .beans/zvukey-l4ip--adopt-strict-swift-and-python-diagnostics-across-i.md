---
# zvukey-l4ip
title: Adopt strict Swift and Python diagnostics across inherited sources
status: todo
type: task
priority: normal
created_at: 2026-12-19T16:23:54Z
updated_at: 2026-12-25T16:50:19Z
parent: zvukey-x0ts
---

On the upstream iOS tree at a665894a, default SwiftLint reported 6,814 findings. Pyright found 31 in the two vocabulary conversion scripts with dependencies resolved. These tools had no project configuration or CI gate. Keep comparing changes with that baseline during adoption.

- [ ] Establish project configurations in a dedicated change with all modules resolved.
- [ ] Fix existing findings in small groups by rule and verify each group.
- [ ] Enable CI enforcement when the tree checks cleanly.

## Baseline follow-up

All seven changed Python files now pass Pyright with the converter dependencies installed. A small synthetic TFLite and trie input produced the same JXLM bytes as the upstream converter. No real language pack was used. Xcode compiled the app, keyboard, widget and tests with Swift warnings as errors. The remaining setup and inherited SwiftLint work stay separate.
