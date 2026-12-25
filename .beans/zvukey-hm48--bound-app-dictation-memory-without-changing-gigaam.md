---
# zvukey-hm48
title: Bound app dictation memory without changing GigaAM recognition
status: completed
type: task
priority: high
created_at: 2026-12-24T07:16:16Z
updated_at: 2026-12-25T16:50:07Z
parent: zvukey-ge22
---

Long recordings increase memory pressure on older phones. Keep the current pause boundaries and fallback formats, and compare both local variants before adopting changes.

- [x] Establish a baseline for typing, short and long dictation. Trace the recorder, the app reader, the keyboard reader and the decoder.
- [x] Reduce avoidable buffering with coverage for silence, cancellation, formats, errors and chunk boundaries.
- [x] Compare both variants with the previous reader, verify long input memory and run the full suite.

## Contract and verification

The app recorder writes 16 kHz mono PCM. GigaAMTranscriber reads the finished file and passes exact sample spans to GigaAMDecoder for both models. Reuse the shared pause detector for the keyboard and fallback reader without changing either one's limits, thresholds, text or error policy. Verify with xcodebuild test -scheme HEXMobile -only-testing:HEXMobileTests/GigaAMTests -only-testing:HEXMobileTests/GigaAMRecordingTests -only-testing:HEXMobileTests/StreamingAudioResamplerTests, the dictation comparison and the full suite.

## Summary of Changes

The app scans long mono PCM at 16 kHz in one-second blocks and holds one uncapped phrase at a time. It retains the original cut points and the resampling path for short clips and other formats. The keyboard keeps its own memory limits. Silence, bad files, short reads, missing data, invalid input formats, cancellation and rejection of partial output have tests.

Both GigaAM variants matched all 16 raw transcripts and all 13,053,176 input samples per model across 207 spans. On the 120-second paused clip the largest phrase held 62,560 of 1,936,285 samples. Dense speech still needs the longest uninterrupted phrase. The six long Russian clips scored 0/585 edits with Dev and 6/585 with Multilingual before and after. A phone still needs room for the decoder and scratch buffers. The full simulator run passed 1,715 tests with 15 optional skips.
