---
# zvukey-uqdf
title: Keep the first GigaAM recording after a keyboard language switch
status: completed
type: bug
priority: normal
created_at: 2026-12-20T01:37:04Z
updated_at: 2026-12-25T16:49:47Z
parent: zvukey-wefc
---

A warm recording can miss the first tap when the selected language and Start reach the app together. The paused and immediate cases need the same real local decoder and separate synthetic keyboard views. Leave the submitted beta and microphone defaults as they are.

- [x] Compare an immediate tap with a tap after the language settles for each model.
- [x] Keep a ready decoder available through Russian and English changes without replaying old commands.
- [x] Check the regression, cancellation, expiry and the iPhone suite. Document the result.

## Reproduction

On the iPhone 17 simulator, synthetic recordings passed four times per decoder with a wait for language selection. Both Dev and Multilingual v2 dropped an immediate Start on the English-to-Russian keyboard switch. The warm loop marked the command consumed in the preparingModel phase. The first recording passed, as did the cold handoff.

## Summary of Changes

Keep the selected GigaAM decoder ready and update the formatting language synchronously. The first Start after switching languages now reaches the recorder without a retry or queued commands. The new offline regression failed before the fix and passed after it. Both real models each handled four consecutive synthetic captures across English, phonetic Russian, standard Russian and English again with a single load. The iPhone simulator suite passed 1,469 tests with 22 skips and no failures. The test simulates the microphone and host state. No physical phone result or change to the submitted build is implied.
