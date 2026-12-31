# 0002. Let the keyboard run GigaAM Dev on request

## Status

The per-turn verification rule is superseded by
[ADR 0014](0014-gigaam-verification.md).

## Date

2026-12-20

## Context

[ADR 0001](0001-host-gigaam-dictation.md) requires a trip through the app
after a mic session ends. On iOS 26+ the keyboard already has its own
capture path. A simulator probe found that mapped Dev weights and bounded
checksum buffers kept the decoder's working set well below the file size.
The [keyboard's memory limit](https://developer.apple.com/documentation/UIKit/creating-a-custom-keyboard#Limit-memory-usage)
varies by device. The app's prebuilt decoder enables Metal on iPhone.

## Decision

Keep the app as the default and the only route for Multilingual. On opt-in,
publish a verified Dev copy atomically to the App Group. Keep the app's file
usable when the copy is removed. Link an extension-safe, CPU-only build of
the same transcribe.cpp revision into the keyboard. Keep widgets independent.

Check the OS, Full Access, file, capture and memory before starting. Prefer a
warm session. Preserve explicit remote consent and the protected-field rules.
After Stop, verify the file again, decode bounded, pause-aware windows serially
and insert one complete result. Interrupted records add an optional formatting
language. Older records remain readable.

## Consequences

Enabling the experiment may use another 255 MB of storage. The build now
needs a pinned CMake tool and source archive. A cold keyboard may still
offer the app. Real microphone behavior, latency and memory ceilings need
[device testing](../../ios/docs/build-and-test.md#check-gigaam-with-synthetic-speech).
Check the runtime pin, attribution and both architectures together on updates.
