---
# zvukey-py8c
title: Type Russian from Latin keys in ZvuKey
status: completed
type: feature
priority: normal
created_at: 2026-12-20T04:32:51Z
updated_at: 2026-12-25T16:49:50Z
parent: zvukey-vybv
---

Align the iPhone phonetic typing experience with the live bilingual demo. Preserve English, standard Russian, both existing phonetic layouts, protected fields and on-device typing.

- [x] Compare the public demo with the keyboard layout, input path and settings
- [x] Implement the missing Latin-key behavior and make it discoverable
- [x] Test typing, editing, layout switching and privacy boundaries
- [x] Update guidance and verify the release inputs and iPhone experience

## Design

Show Latin QWERTY positions alongside Cyrillic output on both existing phonetic maps. Offer Русский (транслит) separately. It composes Latin sequences such as sh, zh and ya directly in the host. Use the existing keyboard language list for selection and the Russian dictionary and dictation route for output. Preserve literal input in private fields.

## Summary of Changes

Both phonetic maps show Latin faces with Cyrillic tap results. Русский (транслит) adds context-sensitive combinations and stepwise Backspace, with guarded editing shared with Korean. Updated Settings examples, docs and tests for protected fields, delayed text, selection, switching, dictation routing and split keyboards.

Verified iPhone simulator typing and visual fixtures, the full suite (1,485 passed, 21 optional skips) and focused rerun (387 passed, 2 optional skips). Both deterministic 2,000-sentence English replays passed with the built-in fallback, matching baseline at 4.05% noisy error and 0.10% clean changes. No signing or upload.
