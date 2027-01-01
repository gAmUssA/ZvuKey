---
# zvukey-cfe4
title: Let people hide English QWERTY corner hints
status: draft
type: feature
priority: normal
created_at: 2027-01-01T02:28:07Z
updated_at: 2027-01-01T02:28:07Z
parent: zvukey-qrur
---

## TestFlight feedback

A build 21 tester asked how to hide the small numbers, punctuation and other symbols on English letter keys. There was no attachment. At 02:26 UTC on 1 January 2027, App Store Connect had six feedback submissions across 21 builds, one new since the previous check, and no submitted crashes. No new report concerned the build 20 download indicator.

## Current behavior

Checked the build 21 source at d07e6fb9e. [Corner hints](../ios/HEXMobile/Settings/KeyboardPlacementSection.swift) offers Left and Right. Turning off Key flicks disables the downward gesture. [English QWERTY](../ios/HEXShared/FullKeyboard/KeyboardHints.swift) keeps the hints for long presses. Number row removes the digit hints alone. [The renderer](../ios/HEXShared/FullKeyboard/KeyboardKeyPlaneView.swift) draws any available hint.

## Proposed change

Consider a separate visibility control for English corner hints under Keyboard → Full → Placement. Keep the current default and remember the chosen side. Hiding the labels should preserve long presses and the separate Key flicks preference. Leave Russian and Транслит hints unchanged. Check normal and split layouts, the practice view and VoiceOver before shipping. No app behavior changed during this review.
