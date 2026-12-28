---
# zvukey-nua6
title: Guide two local dictation attempts on older iPhones
status: completed
type: feature
priority: normal
created_at: 2026-12-28T07:11:02Z
updated_at: 2026-12-28T08:09:18Z
parent: zvukey-bl0x
---

Compare two actual keyboard reports with a short public sample, using opt-in local diagnostics. Keep only transient results in the guided view. No text or audio in the report, no automatic sharing or settings changes.

- [x] Accept fresh reports in order with the existing consent, expiry and privacy checks.
- [x] Show model, fallback, memory and time after Stop for each attempt. Provide a clear retry and exit.
- [x] Verify failure, cancellation, revocation and both languages. Document physical phone measurement.

## Contract

KeyboardDictationFeedback remains the only production writer of local reports. The app owns consent and clearing. LocalDictationReports exposes a read of the same version 1 report limited to a newer completion under the current consent. Keyboard diagnostics and the guided test are the only consumers. The guide holds up to two results in view state for at most ten minutes. No new shared keys, files, permissions, microphone capture, model changes or network calls. Verify with xcodebuild test -only-testing:HEXMobileTests/LocalDictationReportTests -only-testing:HEXMobileTests/GuidedDictationTests, synthetic report fixtures and simulator navigation.

## Summary of Changes

Under Dictation → Keyboard diagnostics, the optional guide presents an English or Russian sentence for two attempts in Notes. It requires a new report and a user confirmation for each step. Failure and unrelated results can be retried. Only matching models, locations and fallback reasons get a timing comparison. Consent changes, cancellation, leaving the screen and a ten-minute limit end the test.

All 21 diagnostics tests passed. An iPhone 17e simulator also passed the English comparison, Russian mismatch and retry, cancel and resume, Simplified Chinese and accessibility text-size journeys. A temporary simulator app supplied synthetic reports through the same App Group. Launches with both system appearances used ZvuKey's dark theme. No live audio or physical iPhone performance measurements. See the guided test in ios/docs/dictation.md for the phone steps.
