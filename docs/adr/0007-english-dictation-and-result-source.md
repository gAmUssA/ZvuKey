# 0007. Separate English dictation from the saved model and the completed result

## Status

proposed

## Date

2026-12-23

## Context

GigaAM can hear English as Cyrillic even with English formatting selected.
Changing the saved model can replace downloaded files. A second decode
adds memory pressure and can turn Russian speech into unrelated English.
The selected model also cannot tell us which decoder succeeded after a
fallback or which recording a delayed insertion belongs to.

## Decision

The app and keyboard share one optional Boolean in the existing App Group,
`settings.dictation.englishOnly`. Missing values mean off. The shortcut
overrides recognition until turned off or a new language or GigaAM choice
is made. It preserves the saved language, model and typing layout. Use an
eligible cached Parakeet V2 or English Apple Speech. Keep the existing
permissions, memory limits and relay opt-in. Finish active app recordings
before preparing another engine.

Carry an optional, stable recognizer ID with the completed result through
the existing snapshot and held-dictation records. Accept only known IDs.
Older readers ignore the field and new readers omit the label for unknown
or missing IDs. The ID expires with its result. Keep the relay outcome
separate so a local fallback can explain why the relay failed. A relay
success carries only its validated display name. A later provider change
must leave completed results alone. Older results without that name show
a generic relay label. Preserve the existing rules for offering
[spelling review](0006-english-dictation-spelling.md).

## Consequences

Switching back needs no saved-settings migration or second transcription.
Apple may need an English speech asset. A phone with neither usable engine
must report the setup problem. The display needs to fit alongside Review
and Undo. New recognizers must carry their own IDs through every insertion
path. A smaller model still requires [device tests](../../ios/benchmark/dictation/older-iphones.md).
