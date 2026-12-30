# 0012. Offer TinyASR Lite for one keyboard language at a time

## Status

Accepted on 2026-12-29 for an opt-in experiment.

## Context

A shorter download helps people try dictation on older iPhones. Download size
alone predicts little about keyboard memory. The [simulator study](../../.beans/zvukey-cdfp--evaluate-telegram-tinyasr-in-the-ios-keyboard.md)
compared the same decoder with heap and file-backed integer weights. All 707
paired transcripts matched. In that harness the full keyboard peaked at
74.0 MiB with stock streaming and 45.8 MiB with mapped weights. The simulator
cannot establish a safe memory limit on a phone.

The [language study](../../ios/benchmark/dictation/older-iphones.md#tinyasr-on-the-mac)
also found that automatic identification frequently chose Russian for
English speech read with a Russian voice. Keep language choice explicit.

## Decision

XcodeGen builds the [pinned TinyASR runtime](../../ios/TinyASR/Cargo.toml)
from source with a small Rust adapter. ZvuKey uses its C API for the
quantized English, Russian and Ukrainian model. The runtime and notices ship
in the app. Only an explicit download obtains speech data.

The containing app owns installation and removal. It verifies compressed and
expanded files, creates a CPU-specific panel file, verifies that file, opens
the decoder and publishes one complete directory by rename. No process
modifies a published file. Unlinking a file preserves any live read-only
mapping until the last decoder drops it. The keyboard validates the hashes
and the panel layout before decoding. We trade about 37 MB of storage for
less private memory.

The App Group key `keyboard.tinyASR.v1` stores only `ru`, `en` or `uk`.
Absent and unknown values mean Off. The app can enable or remove that
choice. The keyboard can switch an enabled language. Neither writer changes
the typing layouts or the app's saved recognizer. Older readers ignore
the key and tolerate an unknown `tinyASRLite` result ID. Change the
`tinyasr-lite-v1` directory and panel header version together if their
contract changes. Incompatible files require a fresh install.

The active app mic session and English once retain their existing routes.
Full Access, microphone permission, a working capture page and an eligible
field are still required. Bind one recording to the original field and
language. Stop work on hide, field change, cancellation or withdrawn consent.
A TinyASR job cannot use the relay, produce a held result or insert partial
text. On resource or decoder failure, only an installed Apple recognizer in
the requested language may retry the same clip. Silence ends the job.

## Consequences

The keyboard decodes 320 ms blocks while capture continues. The worker
consumes samples from the existing 16 kHz WAV and observes the latest
committed frame count. Memory pressure, a second simultaneous decoder and
recordings over 90 seconds end TinyASR work. A failed load can temporarily
pause the option. The existing optional diagnostic can report the engine,
fallback, time after Stop and available memory without recording any words.

Keep the default unchanged pending [phone checks](../../ios/docs/dictation.md#tinyasr-lite).
Mixed-language accuracy, names, long recordings, background memory pressure
and battery cost remain device-test questions.
