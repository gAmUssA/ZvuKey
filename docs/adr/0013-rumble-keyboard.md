# 0013. Run Rumble 2 Flash on short recordings in the keyboard

## Status

Accepted on 2026-12-30 for an opt-in experiment. Extends
[the TinyASR decision](0012-tinyasr-keyboard.md).

## Context

A short English sentence can turn into Cyrillic when automatic language
detection follows a Russian accent. [Synthetic replays](../../ios/benchmark/dictation/rumble.md)
support testing an explicit language hint. The model also needs substantially
more space than TinyASR Lite and its memory cost on an iPhone is unknown.

## Decision

The app owns download and removal. It verifies the pinned
[Kaption conversion](https://huggingface.co/kaptionai/rumble-2-flash-ane)
of [Reson8 Rumble 2 Flash](https://huggingface.co/Reson8/Rumble-2-Flash)
before bounded extraction. It compiles the eight-second Core ML encoder
locally, rearranges the decoder tensors for a read-only mapping and checks
the output against fixed digests. It publishes a single complete directory
by rename. Staging and model data are excluded from backups. Files remain
immutable until removal. Reinstall to repair an incomplete pack.

The app writes `rumble-2-flash-v1/compiler.json` once per installation.
It stores `schema_version` 1 and a `digests` dictionary of relative Core ML
paths and SHA-256 hashes. This detects damage to device-generated files.
The trusted pins for the source archive, weights, vocabulary, filters
and decoder live in code. The keyboard checks sizes for availability
and verifies contents off the typing path before recognition. Incompatible
files or versions require a new install. Version the directory when the
decoder layout changes.

The app enables the experiment only after a language selection. The keyboard
can change the enabled language. Both use the App Group dictionary
`keyboard.rumble.v1` with two strings, `schema_version` equal to `1`
and `language` equal to `ru` or `en`. An absent or invalid value means
Off. Selecting either pack clears the other choice. Conflicting valid
choices disable both until reselected. Off and removal clear the selection.
TinyASR keeps its existing key, format and Ukrainian support. The app model,
typing layouts and active mic session stay independent. Older readers can
ignore the added key and the `rumble2Flash` recognizer ID.

For an eligible keyboard request, release the capture page after Stop,
check the full 16 kHz mono recording and run the encoder once. Release it
before decoding with the keyboard’s existing CPU build of transcribe.cpp.
Require at least 48 MiB of available memory before load, 32 MiB before
decoding and an 8 MiB reserve before and after Core ML prediction and
during generation. Reject incomplete token streams and sustained loops. Two consecutive interrupted loads on a build
pause the model. The user can reselect a language to retry.

A recording belongs to one field, language and model. Preserve the Full
Access, protected-field, English once, remote-provider and app-session
rules from the Lite experiment. Longer clips and recoverable failures may
retry the complete recording with installed Apple Speech in the requested
language. Check the writer’s frame count against the WAV length and size
before inference and again before a retry. An incomplete recording,
silence or cancellation ends the turn. Never use the relay or hold a
result after the field goes away.

## Consequences

Rumble is a separate download with no effect on the default recognizer.
The general-purpose speech check also runs in GigaAM Dev without needing
a Rumble download. The [device checks](../../ios/docs/testflight.md#try-rumble-and-gigaam-dev-in-build-19)
must establish how often phones fall back, restart or heat up before we
consider broader use.
