---
# zvukey-eh9p
title: Show installed speech and Russian pack file sizes in Settings
status: completed
type: feature
priority: normal
created_at: 2026-12-27T04:37:24Z
updated_at: 2026-12-27T05:19:21Z
parent: zvukey-x0ts
---

Build the Model files disclosure from study zvukey-tjhm. Keep the card local, read-only and confined to the existing model management page.

- [x] Count verified installed files and handle missing, partial, linked and unavailable entries with synthetic tests.
- [x] Show localized totals and a breakdown. Refresh the visible page when installs, copies or app activity change.
- [x] Verify the native page in both languages with accessibility text, check the typing baseline and run the iPhone suite.
- [x] Add What's New and bilingual tester notes with the iPhone checks.

## Summary of Changes

Added a native Model files disclosure in Dictation → Russian and English. It reads metadata for the two GigaAM models, the separate keyboard copy of Dev and the two Russian packs. It labels incomplete totals and excludes staging downloads. Disabling the keyboard copy preserves the app model. Returning to the app refreshes the controls and the breakdown together.

The iOS 27.0 iPhone 17e simulator showed 701.3 MB with both Dev files and both packs. Turning the switch off left 446.3 MB. Turning it on restored 701.3 MB. Removing and restoring the grammar receipt while the app was in the background changed both the pack label and the subtotal. A smaller iPhone SE simulator showed no downloads before and after a cancelled transfer.

Both languages passed the expanded screen accessibility audit, a separate larger text layout check and a What's New launch check. The focused iPhone run passed 76 tests without skips. The first full simulator run passed 1,809 tests with 27 conditional skips. The deterministic English replay matched all 6,002 outputs, suggestions and quality results from the main baseline. The release milestone records the final signed configuration. Spoken VoiceOver and older physical iPhones remain tester checks.
