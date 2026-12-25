---
# zvukey-ro7l
title: Offer Quick Fix for requested grammar and writing edits
status: completed
type: feature
priority: low
created_at: 2026-12-20T14:34:25Z
updated_at: 2026-12-25T16:49:56Z
parent: zvukey-sgj1
---

Give the writer a small Quick Fix button to request an AI grammar correction or rewrite. Keep it entirely opt-in. Never change text as the person types.

- [x] Choose a compact, accessible entry point and review it on small and split keyboards.
- [x] Prefer on-device processing. Explain what text will be used and keep protected fields off limits.
- [x] Let the writer preview, apply, undo or dismiss a suggestion. If the selection changes or no model is available, leave the original text intact.
- [x] Verify English, Russian and mixed-language examples along with cancellation, privacy and offline behavior.

## Implementation map

- The keyboard reads traits from KeyboardTextTarget before an explicit request can capture a selection or the latest sentence. DocumentProxyTextTarget remains the host boundary.
- Only the requested span enters the local checker. Apple’s on-device model can propose a correction where available. Basic offline checks cover common errors. Treat all generated text as untrusted and show a review before any edit.
- Apply and Undo are the only writers. Revalidate protection, document identity, selection, text and caret context at each step. Discard the short-lived state on changes or cancellation. No new persistence, shared schema, clipboard, relay or training data.
- Check the shared app and extension sources, privacy audit, focused and full iPhone tests, synthetic host UI and deterministic typing replays. Compare with both pre-change English gates and Real Thumb runs that passed on 631853b4.

The language model now runs inside the extension for requested corrections. See [ADR 0003](../docs/adr/0003-on-device-quick-fix.md). Broader rewriting stays in zvukey-m25b as a separate, explicit request.

## Summary of Changes

- Added Quick Fix to the full keyboard and compact bar. Review a native selection or the latest sentence up to 240 characters. The writer can dismiss, apply or undo a suggestion. Changes to the field, its protection, selection or nearby text invalidate the request.
- Use Apple’s on-device model when it supports the language. Basic English and Russian checks keep working offline. The keyboard filters generated replies and guards against changes to names, numbers, negation and direction. It uses no microphone, clipboard, relay or new persistent storage.
- Covered the real keyboard in an editor on two simulators, including Full Access off, split placement, the compact bar, English model and Russian basic checks, mixed scripts and stale selections. The full suite passed 1578 tests and skipped 23 optional cases. Both deterministic typing replays and Real Thumb checks passed before and after. Optional neural weights were absent.
- Checked source and binary privacy, branding, the unsigned iOS release build and the research targets. Physical device testing and TestFlight distribution remain separate. General rewriting is tracked in zvukey-m25b.
