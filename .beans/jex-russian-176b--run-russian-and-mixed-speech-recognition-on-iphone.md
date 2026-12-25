---
# jex-russian-176b
title: Run Russian and mixed speech recognition on iPhone
status: completed
type: feature
priority: normal
created_at: 2026-12-19T15:19:10Z
updated_at: 2026-12-25T16:49:45Z
parent: zvukey-jxzh
---

Apply the Russian speech lessons from Talk Dirty to Me to keyboard dictation.

- [x] Trace model selection, local inference, keyboard handoff and privacy.
- [x] Provide an on-device path with verified model delivery and local fallback.
- [x] Exercise realistic synthetic input, failures and documentation.

## Summary of Changes

Added optional GigaAM Multilingual v2 and Dev to the iPhone app. Both decode Russian and English offline through the keyboard bridge. Verified the real downloads, integrity errors, pause handling, language switching, fallback and result delivery with synthetic recordings on the simulator. The unsigned arm64 build passed the privacy audit. Hardware validation is documented separately.
