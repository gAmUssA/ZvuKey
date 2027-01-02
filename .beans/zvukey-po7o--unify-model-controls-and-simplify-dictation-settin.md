---
# zvukey-po7o
title: Unify model controls and simplify Dictation settings
status: completed
type: feature
priority: normal
created_at: 2027-01-02T03:39:12Z
updated_at: 2027-01-02T04:25:52Z
parent: zvukey-4gyr
---

Bring the app’s model settings together and make the common dictation controls easy to find.

- [x] Trace every route and current model control. Locate the duplicate choices and constraints.
- [x] Consolidate selection, downloads and model files while keeping current settings and compatibility.
- [x] Simplify Dictation, keep recording tests easy to reach, and reconnect entry points.
- [x] Check navigation, model states, translations and accessibility in the real app. Run the iPhone tests and update the guides.

## Boundaries and verification

- Home, keyboard links and debug snapshot launches write the navigation path. The main navigation stack maps it to Dictation, the model list and each model detail. Preserve Home’s four top-level settings rows and the direct Parakeet shortcut.
- DictationController and KeyboardSpeechRoute report the app and keyboard separately. Keep the existing settings, model loaders, shared downloads and pack installers as the only writers. Navigation and status reads must never select, download, remove or grant data access.
- Test with xcodebuild test for the menu, speech policy, toggle and controller suites and then the full iPhone suite. Check actual launches for English, Russian and Simplified Chinese, compact and standard builds and keyboard regression renders.

## Model files

The previous page counted GigaAM and two writing packs only. A central screen must distinguish installed model files, incomplete copies, active transfers and files managed by iOS. Keep reads off the main actor. Test with isolated synthetic files and guard against symlinks, duplicates and staging folders.

- [x] Check file totals across standard and optional downloads and keep the model list accurate when files are missing.

## Summary of Changes

Dictation opens with the current app and keyboard choices. Models and downloads brings together standard models, both GigaAM variants, TinyASR Lite, Rumble 2 Flash and the optional Compact Ultra trial. Model files counts published speech folders and Russian text packs, deduplicates hard links and excludes staging files. Changing the app model preserves the keyboard-only selection.

Voice, Text and Tests and diagnostics group the remaining settings. The Parakeet card and translation shortcut go to their controls with Back navigation. Added English, Russian and Simplified Chinese guidance and updated the iPhone checks.

The standard iPhone suite passed 1,984 tests with 39 conditional skips and no failures. Verified real menu navigation on the simulator, installed GigaAM switching, the saved cellular choice, Russian text pack links, accessibility text sizes and both inner window sizes using Xcode resize. Physical hinge transitions and spoken VoiceOver remain device checks.
