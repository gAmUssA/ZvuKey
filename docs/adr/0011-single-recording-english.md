# 0011. Keep language overrides and recovery local to one recording

## Status

accepted

## Date

2026-12-26

## Context

Switching English only changes the shared dictation preference. A speaker can
also need English for a single message. GigaAM Dev can return no words for
audible English. We need a way to retry that respects the lifetime of the audio
and to distinguish model failures from resource limits on testers’ phones.

## Decision

The keyboard requests English for one capture, either in the extension or via
the warm app command. An absent request uses the saved settings. Use a ready
English Parakeet V2 or installed on-device Apple English. Do not change the
language, prepare new model weights, translate, stream, or upload that capture.
An interrupted capture retains its own request under the existing expiry rule.
The app and keyboard identify the active one-time request in an optional
snapshot flag. Use that flag for the language and translation indicators
only. Old snapshots without the flag continue to display the saved choice.

Offer a new recording after an audible empty Dev result in the same eligible
field. Never retain the recording for a retry. Energy is a heuristic for
activity. It cannot identify the speaker’s language or distinguish all noise.

Only the app controls consent for a local diagnostic. The keyboard checks field
eligibility and consent and saves at most the latest eligible local outcome.
The app can read, clear or explicitly share a report made from fixed fields.
Keep relay consent, diagnostics and the separate typing log independent.

## Consequences

Missing English assets can prevent the one-time request from succeeding. The
next ordinary recording still uses the saved engine. New command fields are
optional. A cleared or disabled report cannot be restored by an older job.
We cannot infer dictation accuracy or reconstruct the input from a report.
