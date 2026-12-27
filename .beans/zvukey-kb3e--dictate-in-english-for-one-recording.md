---
# zvukey-kb3e
title: Dictate in English for one recording
status: completed
type: feature
priority: high
created_at: 2026-12-27T01:09:01Z
updated_at: 2026-12-27T02:05:06Z
parent: zvukey-60c7
---

Add English once to the keyboard waveform controls without changing English only or the saved model.

- [x] Scope the override to one recording. Cover cancellation, language, model, eligibility and fallback.
- [x] Connect the keyboard and expose English and Russian controls.
- [x] Verify the release configuration and document behavior.

## Verification

The simulator showed English once and Language together in both languages. Selecting English once started the preview. Tests cover one-shot English, ready V2, missing English assets, cancellation and the next Russian recording. The shortcut skips translation and the relay.

## Summary of Changes

Added English once on both keyboard sizes, in English and Russian. The one-recording request can use a ready Parakeet V2 or installed Apple English. Existing app and keyboard commands still default to the saved model. The app and keyboard share the optional request without changing the user's language, layout, translation or model settings.

The fresh public configuration passed 1,799 tests with 22 conditional skips. The separate Compact Ultra configuration passed all 247 selected checks, including the same dictation cases and a real optional download. See ios/docs/dictation.md and the build 15 phone checklist in ios/docs/testflight.md.
