# 0008. Serialize app microphone activation and release

## Status

proposed

## Date

2026-12-24

## Context

The app shares an audio session between a warm microphone and recordings.
A synchronous activation can block the main thread. Starting requests in
independent tasks lets a late activation outlive a cancellation or a
release undo the next recording. Permission, route and interruption
callbacks can also arrive after the user turns the microphone off.

## Decision

The app audio manager orders session transitions on the main actor. Wait
for the previous transition to finish before changing the category or
starting audio. Use asynchronous activation and deactivation on iOS 27
with a supporting toolchain and keep the synchronous call on earlier
deployments. A cancelled activation can still acquire the session. Queue
its release before another start and notify other audio on deactivation.

The controller checks ownership after permission and activation. The
manager keeps the pending capture token until the recorder task resumes.
Only the current request can install a tap, start recording or publish
its result. The keyboard command and result formats stay unchanged.

## Consequences

A new start can wait for an older system call. Tests must exercise late
success, cancellation, failure and recovery. Check route changes and
audio restoration on a phone. The keyboard's independent WebKit capture
keeps its own audio lifecycle.
