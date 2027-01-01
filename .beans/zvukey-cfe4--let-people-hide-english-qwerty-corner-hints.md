---
# zvukey-cfe4
title: Let people hide English QWERTY corner hints
status: completed
type: feature
priority: normal
created_at: 2027-01-01T02:28:07Z
updated_at: 2027-01-01T04:05:19Z
parent: zvukey-qrur
---

## TestFlight feedback

A build 21 tester asked how to hide the small numbers, punctuation and other symbols on English letter keys. There was no attachment. At 02:26 UTC on 1 January 2027, App Store Connect had six feedback submissions across 21 builds, one new since the previous check, and no submitted crashes. No new report concerned the build 20 download indicator.

## Current behavior

Checked the build 21 source at d07e6fb9e. [Corner hints](../ios/HEXMobile/Settings/KeyboardPlacementSection.swift) offers Left and Right. Turning off Key flicks disables the downward gesture. [English QWERTY](../ios/HEXShared/FullKeyboard/KeyboardHints.swift) keeps the hints for long presses. Number row removes the digit hints alone. [The renderer](../ios/HEXShared/FullKeyboard/KeyboardKeyPlaneView.swift) draws any available hint.

## Proposed change

Consider a separate visibility control for English corner hints under Keyboard → Full → Placement. Keep the current default and remember the chosen side. Hiding the labels should preserve long presses and the separate Key flicks preference. Leave Russian and Транслит hints unchanged. Check normal and split layouts, the practice view and VoiceOver before shipping. No app behavior changed during this review.

## Implementation

- [x] Let people hide English letter-key hints while keeping the chosen side, long presses and independent flick preference.
- [x] Teach hold and downward flick on a real English key in Try ZvuKey. Cover hidden hints, flicks off, VoiceOver and the different Russian behavior.
- [x] Verify settings, typing and lessons in tests and the simulator. Update translations and docs.

- [x] Show which symbol will be inserted before the finger lifts. Verify hold, flick, cancel and release with hidden hints.

## Summary of Changes

Added **Keyboard → Full → Placement → Show corner hints**, on by default. English QWERTY can hide the labels without changing Hint position, Key flicks, holds or VoiceOver actions. Russian and Транслит keep their own hints.

Build 22’s What’s new opens **Type symbols**. The practice field checks the key, symbol and committed gesture, accepts either English shortcut, and checks the two gestures separately. It adapts to Number row, Russian holds, disabled flicks and VoiceOver. The lesson and settings are available in English, Russian and Simplified Chinese.

The original hold and drawing tests failed before the change. The focused run passed 345 tests. A new preview test failed before the release cue was connected. All 61 practice, navigation, placement and Duo checks then passed. With the hint hidden, the simulator showed “Lift to type 3” before entering any text or awarding a checkmark. On a simulator, hiding the labels, restarting, holding and flicking e produced 33. The number-row exercise produced @@. Russian ю produced an em dash. The VoiceOver check covered accessible actions and the gesture-free control. Spoken feedback on an iPhone remains a build 22 device check.
