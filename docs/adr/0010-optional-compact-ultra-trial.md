# 0010. Test Compact Ultra as a separate keyboard encoder

## Status

accepted

## Date

2026-12-24

## Context

The ordinary Ultra plan needs a 131 MiB keyboard allowance. A 6 GB iPhone
can have much less room for the extension. [Oleg Šelajev’s experiment](https://github.com/gAmUssA/ZvuKey/pull/22)
reduces the time window to five seconds. Bundling the encoder would add
about 605 MB for every tester, including people who cannot run it. Device
measurements and mixed-language accuracy remain open questions.

## Decision

For the TestFlight trial, stage only the pinned FluidAudio window and
buffer patches. The app and extension both require the versioned notice in
that generated project. Regular projects continue to use the original
Swift package. Keep the external draft separate from this beta.

The app alone can fetch the optional archive, verify the ZIP and all three
model files, compile the encoder and publish a complete versioned folder
in the App Group. No download enables it. A separate switch writes
`experiments.compactUltra.v1`, off by default. The keyboard checks the
receipt, the ordinary multilingual prerequisites and the live memory and
Neural Engine guards. An explicit trial can run even where standard Ultra
fits, so testers can compare both choices on one device.

## Consequences

Installation temporarily needs 2 GB free in addition to the base model.
The app still uses the ordinary engine. Direct keyboard dictation loses
live preview during a trial and may fall back to Apple Speech. The
keyboard records the actual recognizer in the existing optional result
field. Older clients can still deliver the text with an unknown model ID.
No new transcript history, audio sharing or telemetry is introduced.
Interruption protection tracks compact and normal loads separately.

Future encoder changes require a new pin, marker, staging checks and a
compatible reader. See [phone checks and rollback](../../ios/docs/compact-ultra.md).
