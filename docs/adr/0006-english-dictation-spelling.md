# 0006. Offer English spelling in the dictation preview

## Status

proposed

## Date

2026-12-22

## Context

Both GigaAM models can write an English sentence partly or entirely in
Cyrillic. The dictation language controls formatting. A second English
decoder recovered some synthetic examples, but also produced unrelated
English sentences from Russian speech. Running it would add memory and
latency and require sharing another transcript or keeping the recording.

## Decision

Extend [decision 0005](0005-russian-dictation-review.md) with a separate
opt-in under **Review after dictation**. Keep the original speech result.
The keyboard checks the inserted span for two distinct English context
words and known pronunciations. It can resolve one additional word if
the Russian swipe dictionary lacks it, the English typing model has a
unique spelling and that spelling occurs with a neighboring word. Skip
the proposal if any word remains unresolved. Require **Apply** for changes.

`RussianReviewSettings` owns the shared Boolean `settings.reviewEnglishSpelling`.
The settings screen writes it. Absence means off. Both recording paths
capture it at the start of a job. The optional `englishSpelling` field of
`RussianReviewOptions` carries only `standard` or `lowercase` for the
lifetime of that result. Older readers ignore it and older results omit
it. Recheck the live permission and field before offering or applying.

## Consequences

There is no new download, recording, history or model file. Existing
developer spellings still require their own permission. Missed words,
unfamiliar pronunciations and many names will still need manual edits.
Keep [the checks and limitations](../../ios/docs/russian-dictation-review.md)
aligned with the supported cases.
