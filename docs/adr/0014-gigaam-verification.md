# 0014. Reuse verification for an unchanged GigaAM Dev keyboard copy

## Status

Accepted for the opt-in keyboard experiment. Supersedes the per-turn
verification rule in [ADR 0002](0002-optional-keyboard-gigaam-dev.md).
The other decisions there still apply.

## Date

2026-12-31

## Context

The keyboard used to read and hash 255 MB before every Dev recording
could be decoded. The [older iPhone study](../../ios/benchmark/dictation/older-iphones.md#gigaam-dev-in-the-keyboard)
suggested testing verification separately from keeping a model in memory.
The app owns the shared file. It verifies a staged copy, replaces the
published file atomically and assigns a fresh publication ID. It must
never edit the published weights in place.

## Decision

Keep one verification result on the serial keyboard Dev actor. After
a successful turn, reuse that result only for the same publication,
digest, path, device, inode, size and nanosecond-resolution file change
and modification times. Inspect the file itself with `lstat`. Require a
regular file of the pinned size. An unknown publication cannot authorize
reuse. A miss requires the pinned SHA-256 check.

The native loader opens a path. Check identity around that open and
before returning text. Discard a turn if the file or publication changed.
Take the previous proof out of the cache before checking the file. Only a
successful turn can put it back. A process restart starts empty.

Continue to create and release a decoder per recording. Keep the speech
check, eight-second window cap, memory checks, interrupted-load guard,
and requirement for a complete result. The app still verifies its own
model. The keyboard never saves a verification result to disk.

## Consequences

The first turn and any repaired copy still pay the full verification
cost. An unchanged copy can avoid repeated file reads without retaining
a mapping between turns. This relies on the app remaining the sole
writer and publishing immutable files. Revisit this decision before
adding a writer or allowing in-place modification.

[Phone checks](../../ios/docs/build-and-test.md#check-gigaam-with-synthetic-speech)
remain necessary to measure memory pressure, latency and restarts.

## Local report format

`LocalDictationReports` owns the App Group slot `keyboard.localReport.v1`.
Keep the envelope `version` at 1. New entries have `schema_version` 2.
On first read, upgrade a valid unversioned payload or schema 1 with the
original consent and recording time. Legacy entries must omit `devTiming`.
Reject unknown schemas. Old clients ignore the added fields.

Only a successful, consented Dev recording in the keyboard without fallback
can include `devTiming`. It contains a Boolean `reusedVerification` and
nonnegative integer durations `verificationMS`, `loadingMS` and
`recognitionMS`. Their sum cannot exceed the total time after Stop.
No file identity, speech or text is stored. The app reads the same rows
for diagnostics, guided testing and manual sharing. The latest report
expires after 24 hours. Clearing or revoking consent removes its timings.
