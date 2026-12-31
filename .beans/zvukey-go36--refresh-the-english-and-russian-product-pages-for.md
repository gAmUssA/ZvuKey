---
# zvukey-go36
title: Refresh the English and Russian product pages for current dictation
status: completed
type: task
priority: normal
created_at: 2026-12-24T07:15:20Z
updated_at: 2026-12-31T19:12:06Z
parent: zvukey-qyc1
---

Update both gamov.io/zvukey/ pages in the site repository when the release copy is ready.

- [x] Explain English only, the model beside Undo, how to restore bilingual dictation and when Apple Speech takes over.
- [x] Check text, images and the interactive demo against the public beta. Distinguish shipped features from unshipped smaller models.
- [x] Check both languages on phone and desktop. Verify the public invitation and deployed pages after publication.

Build 20 is available to both groups. Keep the existing typing and swipe demos, add interactive Quick Fix and Fix Layout examples, and refresh the bilingual product and TestFlight copy with current screenshots. Avoid hardware speed claims based on simulator data.

Build 20's QuickFixLayout and QuickFixChecker define the positions and sample corrections for the browser demo. The website reads the same letter rows as its typing demo and tests both directions with npm run check. Both page translations and the shared TestFlight data supply the Hugo page, project listing and demo labels. Check them with just build and real browser interactions. Keep public URLs, the invitation, and existing shared settings intact. The app has no changes.

## Summary of Changes

Published the [English](https://gamov.io/zvukey/) and [Russian](https://gamov.io/zvukey/ru/) pages in [website PR 104](https://github.com/gAmUssA/gamussa.github.com/pull/104). The demos now cover both directions of Fix Layout and two grammar examples with Apply and Undo. The guide explains English shortcuts, on-device dictation, experimental models and how to compare two GigaAM Dev recordings. The report screenshots identify the simulator and synthetic speech.

The [Pages deployment](https://github.com/gAmUssA/gamussa.github.com/actions/runs/53022849563) succeeded for 4ccacee. The production build passed all 31 tests. Chromium and WebKit passed 272 layout checks across both languages and themes. Repeated the walkthrough on the live site at 320, 390 and 1440 pixels. All 16 public files checked matched the production build byte for byte. Both buttons and the QR code lead to the public ZvuKey TestFlight invitation.
