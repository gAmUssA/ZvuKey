---
# zvukey-bihs
title: Let beta testers start with typing and try the Russian layouts
status: completed
type: feature
priority: normal
created_at: 2026-12-20T14:34:25Z
updated_at: 2026-12-25T16:49:50Z
parent: zvukey-vybv
---

Help new and returning ZvuKey testers discover Russian typing and send a report they control.

- [x] Separate typing setup from speech downloads and permission requests while preserving existing installs and the dictation flow.
- [x] Teach phonetic typing, transliteration, swiping, switching languages and optional dictation with checkmarks and ephemeral practice text.
- [x] Show What’s New on upgrade and make it easy to find again.
- [x] Prepare editable email to support@gamov.io with only the device model, iOS, app build and configured layout details. Provide a fallback when Mail is unavailable.
- [x] Document and test the flows, privacy boundaries, build and typing regressions.

## Boundaries and verification

Onboarding selects when speech starts. DictationController, keyboard speech preparation and app activation respect this preference. Exercise clean installs, handoffs, relaunches and the saved pages of returning users with XCTest and the simulator.

Home keeps one NavigationStack. Try ZvuKey uses a sheet with the real key plane and a temporary text target. Save layouts only on request. Check the gestures and isolation in the engine and UI. Keep the optional dictation flow explicit.

The app version and build drive What’s New. The feedback draft uses only allowlisted device and layout labels, with a local fallback. Verify the upgrade, email payload, privacy audits and unsigned archive. No TestFlight upload or external email.

## Summary of Changes

ZvuKey starts with typing. People can try the real keyboard in the app without installing it, granting microphone access or preparing speech. Saved setups resume as before. Practice covers both phonetic maps, combinations, phrases, Russian swipes, the space bar and optional dictation. The lesson field and checkmarks last only for the visit. Saving layouts keeps existing languages and keyboard mode.

Build 3 introduces replayable release notes and a report draft with optional device and layout details. The user chooses when to open email or make a temporary, local copy. Reports include no history, logs, audio or screenshots. Added Russian and Simplified Chinese text, tests and an iPhone checklist.

Verified the simulator suite with synthetic GigaAM fixtures, deterministic English and Spanish replays, Russian swipe rankings, first-run and upgrade flows, the dictation bar, a separate host with Full Access off, and missing Mail. The unsigned Release build passed naming and privacy checks. Physical microphone testing and TestFlight distribution are separate. Quick Fix stays in the backlog under zvukey-ro7l.
