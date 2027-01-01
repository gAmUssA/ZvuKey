---
# zvukey-iaf1
title: Investigate missing GigaAM Dev results on Russian-voiced English
status: in-progress
type: bug
priority: normal
created_at: 2026-12-24T23:39:07Z
updated_at: 2027-01-01T04:46:51Z
parent: zvukey-4jsr
---

In the PR 22 comparison (zvukey-rohv), the keyboard Dev recognizer returned GigaAMError.noSpeech on 55 of 180 nonempty English WAVs read by the synthetic Milena voice. The same 55 failed with the ordinary and the opt-in project. Of the 125 transcripts, 110 contained Cyrillic and 9 matched the English sentence after formatting. Accuracy with actual speakers still needs measurement.

- [x] Reproduce with the 36 request and 144 varied cases from the English review corpus. Feed mono 16 kHz PCM16 into the keyboard-dev decoder in an isolated process.
- [x] Separate no text from a low-confidence transcript, verify local handoff or retry affordances, and keep all caller privacy checks.
- [ ] Check a real device with consenting speakers and English-only, mixed Russian/English and silence controls. Retain aggregate outcomes only.

## Build 15 recovery

- [x] Offer a fresh, local English recording after an audible empty Dev result. Exclude silence, cancellation, short taps, stale fields and restricted contexts.
- [x] Verify the retry action, dismissal and cleanup without keeping audio.

## Build 15 evidence

The app and keyboard Dev decoders both returned 7 audible empty results in 36 requests and 48 in 144 varied synthetic English clips. No empty results in 84 Russian and 12 English controls. These are opportunities to offer another recording. Recognition accuracy has not changed.

Simulator checks covered starting a new recording and dismissing the offer. Tests cover silent, brief, constant and long inputs, cancellation, stale replies, field changes and loss of permission. Real speech still needs a consenting tester.

## Phone check after build 15

With consent, compare English once to an ordinary Dev recording using the same short English sentence. Count successful English insertions, empty results and retry offers. Check that the next ordinary recording still uses the saved language and that cancelling leaves no text. Record totals only.
