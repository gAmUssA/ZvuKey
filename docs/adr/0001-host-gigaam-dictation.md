# 0001. Run GigaAM in the containing iPhone app

## Status

superseded by 0002

## Date

2026-12-19

## Context

Russian dictation often includes English names and commands. Apple speech
assets vary by device. The keyboard has a small memory budget, while the
optional GigaAM weights alone occupy 255 MB or 828 MB. The app can finish
a keyboard recording after the user switches back to the text field.

## Decision

Use [transcribe.cpp 0.6.0](https://github.com/handy-computer/transcribe.cpp/releases/tag/v0.6.0)
in the app through a checksum-pinned Swift package. Keep the decoder and
weights out of both extensions. Run CPU inference on an actor, since a
keyboard handoff can put the app [in the background](https://developer.apple.com/documentation/metal/preparing-your-metal-app-to-run-in-the-background).
Reuse the existing recording commands, result delivery and explicit remote
provider preference.

Adapt [Talk Dirty to Me’s pause handling](https://github.com/gAmUssA/talk-dirty-to-me/blob/c7b5dd4/docs/adr/0038-gigaam-long-recordings.md)
and [separate model selection](https://github.com/gAmUssA/talk-dirty-to-me/blob/c7b5dd4/docs/adr/0067-gigaam-dev-models.md).
Download a model only on request. Verify its pinned length and SHA-256
before installation and again on load. Check the decoder variant before
recognition. Share just the selected model ID as a new preference.

## Consequences

After installation, both Russian keyboards and English use the same local
decoder. A cold keyboard asks the user to open the app. A warm session
handles the request in place. The meter is live, and the transcript arrives
after Stop. Recheck memory, latency and background completion on hardware
with each runtime update. See the [operating guide](../../ios/docs/dictation.md#russian-and-english-on-device)
for fallback and compatibility.
