---
# zvukey-qz3y
title: Show English during a one-time recording on the compact bar
status: completed
type: bug
priority: high
created_at: 2026-12-27T02:12:08Z
updated_at: 2026-12-27T02:28:40Z
parent: zvukey-60c7
---

On a simulated iPhone SE, choosing Один раз на английском started a recording but the compact status still read Русский. The saved translation was also eligible for a badge, although this recording always stays as spoken.

- [x] Scope the English label and translation badge to the active request without changing saved settings.
- [x] Cover ordinary starts, one-time English, cancellation, completion, failure and stale requests in tests.
- [x] Verify the compact bar in Russian on a small simulator and recheck the release build.

## Simulator checks

On the iPhone SE (3rd generation) simulator, “Один раз на английском” now starts a recording labeled English. The saved Japanese translation badge disappears during recording on both the English and Russian compact bar. Selecting the shortcut from the full keyboard also keeps the Russian keys. These checks used the preview screens with synthetic text and no microphone.

The first public simulator run passed 1,802 tests with 22 conditional skips. The additional tests for a missing start acknowledgment and an earlier result carried by the snapshot both passed.

## Summary of Changes

The app and keyboard label the active one-time recording through an optional snapshot flag. The compact bar shows English and the translation badge disappears until the recording ends. A stale request, cancellation, failure or loss of access restores the previous display. No saved language or translation preference changes.

On a fresh simulator, 1,803 tests passed and 22 were conditionally skipped. The new timeout and snapshot tests passed. Both English typing runs matched the baseline, and both real-thumb gates passed. The strict lint comparison added no findings. The signed release and group verification are tracked in zvukey-60c7.
