# 0003. Check grammar on request in the keyboard

## Status

proposed

## Date

2026-12-21

## Context

A writer can ask to check a sentence after typing, pasting or dictating it.
The speech recognizers take audio, the optional typing model ranks words,
and dictation cleanup can remove spoken corrections. A grammar check needs
to keep the writer’s meaning and show the proposed edit before it writes.
The app supports iOS 18, and availability of Apple’s language model varies
by device and language.

## Decision

Use a short-lived request inside the keyboard. Check the field traits first.
Send only a native selection or the latest exposed sentence before the cursor
to the checker. Cap it at 240 characters and refuse oversized requests.
Use a fresh session with Apple’s on-device model on iOS 26 or later when
the language and model are available. Keep the framework weakly linked.
Use bounded English and Russian rules for basic checks, including mixed text.
Keep the microphone, containers, model downloads and relay out of this path.

Validate generated text for changes such as altered numbers, negation and
unrelated replies. Show the original alongside the proposal. Write only on
Apply or Undo, after checking that the document, protection, selection and
nearby text still match. Never move the caret to gather additional context.

## Consequences

The full keyboard can check text with Full Access off. The bar and full
keyboard share one review and one undo. Generation has an eight-second
budget. The basic checks can miss errors, and conservative checks can
reject valid changes. A host that truncates its context can make it
impossible to verify an edit or undo. Leave the text in place in that case.

See [Quick Fix](../../ios/docs/keyboard.md#quick-fix) and Apple’s
[custom keyboard text interactions](https://developer.apple.com/documentation/uikit/handling-text-interactions-in-custom-keyboards)
and [model language support](https://developer.apple.com/documentation/foundationmodels/supporting-languages-and-locales-with-foundation-models).
