---
# zvukey-6bw1
title: Publish the ZvuKey product page on gamov.io
status: completed
type: task
priority: normal
created_at: 2026-12-19T19:03:13Z
updated_at: 2026-12-25T16:49:45Z
parent: zvukey-jxzh
---

Use the separate Hugo site repository for the product page. Keep only this delivery record in the app repository.

- [x] Confirm the relevant site workflow and product assets.
- [x] Build and check the page with the pinned site tools.
- [x] Check the public TestFlight handoff and publish after the requested beta milestone.
- [x] Verify production HTML, links, layout and assets.

## Validation
The pinned production build and all 25 site tests passed. Verified both locales in Chromium and WebKit across 59 widths. Tested the demo with each key, physical typing, swipes, alternate letters, single and split space bars, keyboard navigation, themes and a silent recording of the iPhone simulator. No speech or keystrokes leave the demo. The invitation QR decoded from the rendered release preview.

## Publication gate
Opened draft website PR #89 on the dedicated product branch. The owner requested that publication wait until the public TestFlight invitation admits testers. Check the contents of the public Apple page before enabling the install button and QR. Leave the PR in draft until that confirmation.

## Preview checks

The draft pull request passed the GitHub build. Deployment was skipped. Verified all 13 local HTTP responses, including the canonical product URLs in the sitemap, the Projects entry in search, asset bytes and script and stylesheet integrity. Both language pages match the minified build. The Apple page still declined new testers when App Store Connect showed Waiting for Review on December 19.

## Dictating several replies

Both languages now explain the first Open ZvuKey handoff and the optional 15-minute Keep mic warm setting, including the orange iOS microphone indicator. The revised pages passed the local build, 25 tests, accessibility, links, width checks and all 13 HTTP checks. The GitHub draft build passed for 1563bc7. Deployment stayed off.

## Release preview

In a separate local Hugo build, the release flag shows the invitation buttons and QR code. A direct jump to Setup in WebKit could show only the caption. Loading the small QR image with the page fixed that. The code decoded to the exact invitation in all 16 combinations of browser, language, theme and navigation. Both pending pages were unchanged. The draft head 50ecfab passed GitHub CI and deployment was skipped. The public flag stays off until Apple admits testers.

## Summary of Changes

Apple offered public enrollment at the 02:34 UTC check on December 20. Enabled both join buttons and the QR code. [PR 89](https://github.com/gAmUssA/gamussa.github.com/pull/89) merged as 1e719bd. [GitHub Pages](https://github.com/gAmUssA/gamussa.github.com/actions/runs/50571462963) built and published the reviewed version. The GitHub fork now links to [the English product page](https://gamov.io/zvukey/), with [Russian](https://gamov.io/zvukey/ru/) available from either locale.

Both production pages match the local build. Verified 13 HTTP responses, asset integrity, project links, search and the sitemap. The live desktop and mobile demos passed the four layouts, split mode, gestures, playback and privacy checks. Chromium and WebKit covered 1,632 responsive states, 16 accessibility combinations and 16 working QR scans. The main site checkout is synchronized and the merged task worktree is removed.
