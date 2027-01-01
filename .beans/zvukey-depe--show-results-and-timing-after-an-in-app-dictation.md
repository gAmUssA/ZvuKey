---
# zvukey-depe
title: Show results and timing after an in-app dictation test
status: completed
type: feature
priority: normal
created_at: 2027-01-01T19:21:08Z
updated_at: 2027-01-01T20:05:57Z
parent: zvukey-4jsr
---

After an in-app dictation test, show what was recognized and how it performed. Keep ordinary keyboard dictation and private audio separate.

- [x] Map the test paths, available timing, recognition metadata and privacy constraints.
- [x] Capture accurate per-test results and exercise success, fallback, cleanup and failure paths.
- [x] Show a compact, localized result window with suitable recording controls and accessibility.
- [x] Check the real app on small and wide screens with synthetic inputs. Run the iPhone suite and document behavior.

## Implementation boundaries

- SystemAudioManager writes 16 kHz mono WAV files. DictationController owns capture, cancellation, the recognizer that returned text, formatting and deletion. Capture the configured language when recording begins. Use the monotonic time from Stop through the completed pipeline.
- An explicit, foreground Test dictation session consumes the result and may replay its own clip in memory. Keep it on device. Discard it on dismissal, backgrounding or replacement. Home may show the same timing and transcript without retaining a clip. Keyboard, shortcuts, clipboard history and guided reports must never receive test content. No changes to the App Group contract.
- Verify with xcodebuild test for DictationControllerTests, the result tests and the full HEXMobile suite. Use synthetic simulator sessions on small and wide phones to exercise the window, along with the source and binary privacy checks.

## Summary of Changes

Dictation → Test dictation records with the app’s local recognizer. The window shows the final text, time after Stop, recording length, engine, model, configured language and audio format. Before formatting appears only for changed words. Play, Pause and Record again work on the current test. Home → Stats has no replay and clears with the transcript. See [ADR 0015](../docs/adr/0015-in-app-dictation-test.md) for ownership and lifetime.

The iPhone simulator suite passed 1,973 tests with zero failures and 39 optional skips. All 14 result and session tests ran. Both pinned GigaAM models processed synthetic speech. A separate simulator build replaced the microphone input with local synthetic WAV files and muted replay. On the unfolded Duo, checked Play, Pause, resume, re-record, dismissal and an empty reopen. Checked English, Russian, Simplified Chinese and the largest text size on the SE. The standard build verified the Home actions. The local relay checks and the privacy and branding checks passed.

Physical microphone routing, audible playback, headphones and a real warm session remain in the [device checklist](../ios/docs/build-and-test.md#check-in-app-dictation-results).

## System commands

The Action Button and Live Activity send toggle or stop through HexSystemCommandBus. DictateWithHexIntent returns the value to Shortcuts. Tests keep the previous Home transcript intact, so finishing a test through this shared command path must return no text. Ordinary shortcuts must continue returning the current dictation. Verify with xcodebuild test for DictationTestSessionTests and DictationStateMachineTests.

- [x] Reproduce stopping a test with a previous Home transcript and prevent the command from returning it.

Both system-stop tests initially reproduced stale output or orphaned test state. Stop and Toggle now return no text for a test, even on a repeated Stop, and Cancel clears the trial. Confirmed that ordinary dictation still returns its text. The focused 32-test command, controller, timing and audio run passed with no skips.
