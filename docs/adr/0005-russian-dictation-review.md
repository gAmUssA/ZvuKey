# 0005. Offer a local review after Russian dictation

## Status

proposed

## Date

2026-12-21

## Context

A local recognizer can miss a comma or transcribe an English product name
in Cyrillic. An unsolicited replacement can change the writer's meaning.
The host app and keyboard can each complete a recording. They share a
result format and run with different memory limits. The existing
[Quick Fix](0003-on-device-quick-fix.md) preview already verifies the
field and can undo an accepted change.

## Decision

Add an opt-in review of the completed local recording. Send four optional
formatting flags alongside the usual transcript. The keyboard inserts
the same text as before, checks only those words and offers a preview
after the host confirms the exact insertion. Require **Apply** for any
change. Keep developer spellings separately switchable.

Reuse the [Russian grammar](0004-russian-quick-fix.md) model loader's
verification, interruption tracking, CPU runtime and serial executor.
Use a separate, versioned RUPunct Small download. Accept only evidence
for interior commas and a final question mark. Capitalization, familiar
phrases and an explicit list of developer spellings work offline without
the model. Keep manual grammar checks independent of this switch.

## Consequences

Older results and missing settings produce the previous behavior. A
truncated field, insufficient memory or a missing pack can reduce the
number of suggestions. The app owns downloads. The keyboard never needs
a network request to review text. No additional speech decoder runs and
the selected speech model stays in place.

The [grammar comparison](../../ios/docs/russian-dictation-review.md#grammar-comparison)
found that two generative baselines changed many clean controls. Keep
them out of the keyboard. The [speech comparison](../../ios/benchmark/dictation/README.md)
supports retaining separate choices for GigaAM Dev, Multilingual v2
and Parakeet Ultra. Check memory pressure on physical devices before
changing the existing limits.
