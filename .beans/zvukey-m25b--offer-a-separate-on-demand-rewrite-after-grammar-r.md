---
# zvukey-m25b
title: Offer a separate on-demand rewrite after grammar review
status: draft
type: feature
priority: deferred
created_at: 2026-12-21T16:51:25Z
updated_at: 2026-12-24T07:15:20Z
---

Keep broader AI rewriting separate from Quick Fix grammar corrections. Only rewrite on an explicit request, describe the change and let the writer compare, apply, undo or dismiss it. Preserve the same protected-field checks, on-device boundary and document validation as the grammar checker. Include Russian, English and mixed-language examples. Never rewrite automatically.

## Acceptance checks

- [ ] Offer a separate Rewrite action after Quick Fix. Explain when on-device rewriting is unavailable.
- [ ] Let the writer compare, dismiss, apply and undo edits. Check that changes to the original text invalidate the preview.
- [ ] Test Russian, English and mixed text, protected fields, Incognito and offline use. Verify that correction never triggers rewriting.
