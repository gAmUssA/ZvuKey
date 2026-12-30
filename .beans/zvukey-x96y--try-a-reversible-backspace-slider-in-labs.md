---
# zvukey-x96y
title: Try a reversible Backspace slider in Labs
status: completed
type: feature
priority: normal
created_at: 2026-12-30T03:40:06Z
updated_at: 2026-12-30T04:44:44Z
parent: zvukey-7gjd
---

Adapt the idea in [Hex #4823](https://github.com/anomalyco/hex/pull/4823) for ZvuKey. Keep the existing gesture when disabled.

- [x] Add the default-off Labs choice, keyboard setting, accessible feedback and split-aware ruler.
- [x] Track only confirmed deletions from the same field. Abort on uncertain context, private fields or interrupted gestures. Preserve Russian layouts, delete retargeting and existing repeat behavior.
- [x] Exercise reversals, second fingers, Cyrillic, emoji, context loss, split layouts and protected fields. Check the real UI and typing gates.

The Labs switch starts off, responds to the label and uses the existing shared preference format. The English and Russian app notes cover early Done and the slider. Fourteen slider tests passed in the focused 366-test run, including both phonetic variants and the VoiceOver action.

The preview holds no undo buffer. A slide reads a bounded suffix and only sends Delete after a valid release. It rechecks the field, selection and context before each character and before refreshing suggestions. Three failing tests reproduced stale lifts, protected-field reads after a host switch and repeat during a protected drag. All three passed after the fixes, along with tests for context limits, cancellation, Incognito, retargeting and mid-sentence edits.

The 370 focused simulator tests passed, including 18 covering the slider. In a separate iPhone simulator host without Full Access, all seven checks passed with the experiment on. They cover a tap, two words, the cancel zone, an email field with a long drag, an emoji family, a one-letter word and a long text window. With the switch off, the same one-letter drag reproduced the original extra deletion. Checked both translations in the app, light and dark previews, and persistence across installation. The 6,002 outputs, four ordered suggestion digests and scores matched both respective baselines with the optional Gboard weights absent. The real-thumb checks passed.

## Summary of Changes

Added a reversible Delete slider to Labs → Typing on the full keyboard. Drag left to preview words, move back to cancel, or lift to delete. It respects split layouts and offers a one-word VoiceOver action. The switch is off by default. Added English and Russian guidance and updated the build 18 test plan. A physical iPhone and spoken VoiceOver still need a device check.
