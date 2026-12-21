# 0004. Add Russian spelling and optional local grammar checks

## Status

proposed

## Date

2026-12-21

## Context

[Quick Fix](0003-on-device-quick-fix.md) needs to handle a single misspelled
Russian word and complete sentences on iOS 18 and later. System model and
dictionary coverage varies. The existing Russian keyboard has a vocabulary,
but a word’s frequency alone cannot tell whether a verb agrees with its
subject. Large generative models also put pressure on keyboard memory.

## Decision

Reuse the swipe vocabulary and iOS spelling suggestions for word choices.
Extend the storage boundary in decision 0003 for one optional, read-only
grammar pack. Only the app can download, verify, install or remove it.
The keyboard reads it from the App Group and runs a quantized Proofbird
edit tagger using the CPU version of ONNX Runtime. Accept only bounded
word-form changes that pass the Russian dictionary checks. Keep the same
field checks, preview, Apply and Undo. Keep English on the existing path.

## Consequences

The baseline keyboard works offline without a pack. The app and extension
gain a pinned native dependency. The pack has a separate release, its own
checksums and attribution, and a versioned directory. Budget checks,
interruption tracking and an eight-second deadline can suppress a proposal.
Some errors remain uncorrected. Keep the [pack contract and device
checks](../../ios/docs/russian-grammar.md) in sync with future releases.
