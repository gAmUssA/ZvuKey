# 0009. Request a shorter draft separately from grammar correction

## Status

proposed

## Date

2026-12-24

## Context

[Quick Fix](0003-on-device-quick-fix.md) checks grammar with minimal edits.
Shortening a message can change emphasis or intent. Combining those actions
would let a spelling check or dictation review unexpectedly remove words.
Availability of Apple’s writing model also varies by device and language.

## Decision

Only an explicit Rewrite tap after a manual check can start this work.
Keep the grammar result for Back. Use the original captured sentence, up
to 240 characters, without surrounding text, history or unapplied edits.
Disable the action for protected fields and Incognito.

On iOS 26 and later, check the [model and language](https://developer.apple.com/documentation/foundationmodels/supporting-languages-and-locales-with-foundation-models)
at request time. Use a fresh on-device session, a [structured response](https://developer.apple.com/documentation/foundationmodels/generating-swift-data-structures-with-guided-generation)
and the existing eight-second deadline. Only accept a shorter draft that
matches the permitted edits. Independently shorten familiar phrases in
the original when a language or device lacks support, when the draft
mixes Russian and English, or when the generated text fails comparison
or stays unchanged. Keep refusals, errors and timeouts visible.

Show the source, original, differences and word count. Recheck the field,
document, selection and anchors before a request, at delivery and before
writing. Only the existing QuickFixEdit may apply or undo a change.

## Consequences

Both keyboard modes share one review, cancellation path and undo. There
is no new download, persisted text, relay call or permission. Conservative
checks can reject good suggestions. A valid shorter sentence can still
lose nuance, so the writer decides what to keep.

See [usage](../../ios/docs/keyboard.md#shorten-a-message) and
[verification](../../ios/docs/build-and-test.md#check-rewrite-in-another-app).
