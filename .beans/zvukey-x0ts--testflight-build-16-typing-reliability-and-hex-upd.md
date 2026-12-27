---
# zvukey-x0ts
title: TestFlight build 16 — Model files
status: in-progress
type: milestone
priority: normal
created_at: 2026-12-25T16:50:19Z
updated_at: 2026-12-27T05:19:21Z
---

Show the size of each file group on the Russian and English page. Keep the existing speech models and optional Compact Ultra trial. Track broader typing, Hex and device comparisons separately.

- [x] Verify localized file totals, incomplete installs, the separate keyboard copy and typing behavior.
- [ ] Sign the verified main commit with the Compact Ultra trial and check the package before upload.
- [ ] Match the processed upload to the IPA and read back both translations of What to Test.
- [ ] Confirm build 16 is available to the intended TestFlight groups before closing this milestone.

## Phone checks after build 15

Keep the Compact Ultra keyboard trial (zvukey-78f7) separate from the small app model study (zvukey-3sef). Neither has the older-phone measurements needed to change a default. Check microphone transitions (zvukey-1gr2), model selection (zvukey-3anw) and English retries with consenting speakers (zvukey-iaf1). Use the [build 15 checklist](../ios/docs/testflight.md#upgrade-from-build-14-to-build-15). Keep the Russian spelling case (zvukey-fdkq) with the repeatable typing checks.
