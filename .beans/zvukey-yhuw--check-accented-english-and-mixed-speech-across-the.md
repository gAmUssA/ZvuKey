---
# zvukey-yhuw
title: Check accented English and mixed speech across the keyboard and app
status: completed
type: task
priority: high
created_at: 2026-12-24T07:16:16Z
updated_at: 2026-12-25T16:50:07Z
parent: zvukey-ge22
---

Use synthetic regressions and correct Russian controls. Keep all wording changes optional and avoid collecting personal recordings.

- [x] Inspect the English-only recognizer and suggestions on representative English, Russian and mixed examples. Identify reproducible errors.
- [x] Cover the observed failure modes with targeted tests and compare the held-out outputs.
- [x] Document which improvements still require people speaking into actual phones.

## Contract and verification

App and keyboard transcription supply text and language to EnglishDictationReview. The existing review panel may propose a spelling, and only the user's acceptance changes the text. Preserve the original, private field checks, Russian controls and shared formats. Verify with xcodebuild test -scheme HEXMobile -only-testing:HEXMobileTests/EnglishDictationReviewTests -only-testing:HEXMobileTests/EnglishReviewReplayTests.

## Baseline

The Build 9 scores matched a fresh 288-clip run for all three paths. Some synthetic requests merged an article with the following noun, used a Cyrillic stem followed by a Latin suffix, or spelled link as линг. Keep unknown names, Russian words, ambiguous locks/logs and the words or negation lost from the audio out of the changes. Use the 36 requests for examples and report the 144 other sentences separately. These prior synthetic sets are regression checks, not an estimate for speakers.

## Summary of Changes

English spelling can offer one contextual repair for a joined article, a narrowly matched link or a lowercase Cyrillic stem with a Latin ending. It still needs two distinct English clues, an eligible local recording and a tap on Apply. Names, ambiguous words, unsupported mixes and unchanged English have regression cases.

Two replays of 288 synthetic clips on each of the three paths agreed. Multilingual short requests with accepted suggestions improved from 29 to 30 of 36. Both Dev paths stayed at 13 of 36. Stress cases rose from 5 to 6 of 12 and 3 to 4 of 12 respectively. The 144 varied sentences stayed unchanged. No correct sentence was lost. No English proposal appeared on the 96 audio controls or 641 Russian text fixtures. The full simulator suite passed. The phone checklist in ios/docs/build-and-test.md covers real speakers, Apply, dismissal, Undo and model choice.
