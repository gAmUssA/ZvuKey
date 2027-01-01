# 0015. Limit replay to the foreground dictation test

## Status

Accepted

## Date

2027-01-01

## Context

People comparing speech models need to hear what they said and see the
delay after Stop. Keyboard reports are optional and exclude audio and
message text. Ordinary dictation removes its recording after recognition.

## Decision

An explicit test in Dictation settings uses the app’s recorder and local
recognition pipeline. The controller checks capture ownership again after
asynchronous work. Only this test can keep one bounded replay in memory.
It deletes the temporary WAV on the usual path and releases the replay
when the user closes the test, backgrounds the app or starts a new capture.
The test bypasses clipboard history, Home, relay upload and keyboard results.

Home offers timing and recognition details for its own transcript without
a replay. Neither path creates a new App Group message or a stored report.

## Consequences

The app can report a different recognizer than the keyboard. The existing
guided keyboard test remains the way to measure keyboard-only models.
A failed replay leaves the transcript and timing usable.
See the [device checks](../../ios/docs/build-and-test.md#check-in-app-dictation-results).
