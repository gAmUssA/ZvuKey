---
# zvukey-m25b
title: Offer a separate on-demand rewrite after grammar review
status: completed
type: feature
priority: deferred
created_at: 2026-12-21T16:51:25Z
updated_at: 2026-12-25T16:50:09Z
parent: zvukey-hn6j
---

Keep broader AI rewriting separate from Quick Fix grammar corrections. Only rewrite on an explicit request, describe the change and let the writer compare, apply, undo or dismiss it. Preserve the same protected-field checks, on-device boundary and document validation as the grammar checker. Include Russian, English and mixed-language examples. Never rewrite automatically.

## Acceptance checks

- [x] Offer a separate Rewrite action after Quick Fix. Explain when on-device rewriting is unavailable.
- [x] Let the writer compare, dismiss, apply and undo edits. Check that changes to the original text invalidate the preview.
- [x] Test Russian, English and mixed text, protected fields, Incognito and offline use. Verify that correction never triggers rewriting.

## Implementation contract

Only a manual Quick Fix result can start a rewrite. A fresh local request gets the original captured text. It returns a short preview or an explanation to the existing full keyboard and compact bar. QuickFixEdit remains the only host writer. Revalidate the protected field, Incognito state, document, selection, cursor and surrounding text before delivery and Apply. There is no network path, download, transcript or new stored preference.

Use xcodebuild test with synthetic English, Russian and mixed messages, a stubbed model, the real availability check, cancellation, keyboard presentation and integration tests. Verify an unsigned Release build and replay the typing gate with both model settings.

## Verification

[ADR 0009](../docs/adr/0009-separate-on-device-rewrite.md) records the separate request and editing contract. All 66 focused simulator tests passed. In another app with Full Access off, checked an English selection and a Russian sentence containing GitHub. The keyboard left neighboring sentences intact and Undo restored the exact drafts. Moving the cursor, changing the host text and switching to an email field dismissed the preview. Incognito kept the manual grammar check available and hid Rewrite.

On the iOS 27 simulator the system model supported English and reported Russian unavailable. On three runs of the same 42 synthetic drafts the initial version offered 11 previews each time. With stricter comparisons and a fallback that uses only the original, each run offered 5 model edits and 8 built-in alternatives. Two earlier suggestions removed context. Among the rejected prompt variants, including examples led the model to copy example text. The short prompt left 34 of 36 English drafts unchanged in all three runs. These development cases only measure behavior on the fixtures. No device timing or live audio was used.

## Summary of Changes

Added an explicit Rewrite action to the full and compact Quick Fix panels. The writer can return to the original check, compare the proposed shorter draft, dismiss, apply or undo. Apple’s on-device model is optional. A small set of clearly labeled phrases also works offline, including mixed Russian and English. Added practice examples, localized release notes, documentation and regression tests. Both typing replays preserved all 2,000 outputs, suggestion results and quality scores.
