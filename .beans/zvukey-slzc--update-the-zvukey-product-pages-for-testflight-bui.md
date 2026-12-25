---
# zvukey-slzc
title: Update the ZvuKey product pages for TestFlight build 3
status: completed
type: task
priority: normal
created_at: 2026-12-20T16:52:52Z
updated_at: 2026-12-25T16:49:50Z
parent: zvukey-vybv
---

Align the separate gamov.io Hugo site with the released iPhone keyboard. Keep the app sources unchanged.

- [x] Compare the current English and Russian pages with build 3.
- [x] Refresh both pages, project copy, and interactive examples with verified behavior.
- [x] Exercise the pinned build, layouts, accessibility, touch and keyboard interactions.
- [x] Publish via the site PR workflow and verify both live pages, their assets and invitation.

The site still used Cyrillic first on phonetic keys, omitted Транслит, and sent people to Settings before practice. Verified the two phonetic mappings, all combination rules, sample phrases, Russian swipe exercise, and labels against the signed release sources and simulator captures.

Site PR https://github.com/gAmUssA/gamussa.github.com/pull/90 at 14dd0f7 passed the hosted build, 28 local tests, 2,040 responsive layout checks, 80 accessibility scans and 16 QR checks. Chromium and WebKit covered normal and reduced motion, editing, gestures, replay and fallbacks. Updated the sharing image to show Latin keys and Cyrillic hints. The old image remains available.

## Summary of Changes

Published the bilingual keyboard demos, setup and feedback guidance, Projects entry and social preview in [site PR #90](https://github.com/gAmUssA/gamussa.github.com/pull/90). [Pages run 50656020601](https://github.com/gAmUssA/gamussa.github.com/actions/runs/50656020601) built and deployed merge 00965b7ec8284123d6944f2d0737e7b993e30649.

The [English page](https://gamov.io/zvukey/), [Russian page](https://gamov.io/zvukey/ru/) and [Projects entry](https://gamov.io/projects/zvukey/) matched the tested HTML exactly. All 15 HTTP checks passed. Verified all 15 rows and 39 transliteration rules against the app release, then exercised both languages on the live site in Chromium and WebKit. The web swipe lesson is limited to школа. General swipe recognition stays in the iPhone app. Website checks used simulated devices and no live audio.
