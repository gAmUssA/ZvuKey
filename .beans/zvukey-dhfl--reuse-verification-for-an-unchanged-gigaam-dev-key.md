---
# zvukey-dhfl
title: Reuse verification for an unchanged GigaAM Dev keyboard copy
status: completed
type: task
priority: high
created_at: 2026-12-31T15:50:45Z
updated_at: 2026-12-31T16:39:20Z
parent: zvukey-xm4d
---

Build 20 follows the [iPhone 13 Pro Max findings](../ios/docs/gigaam-keyboard-reference.md). Reuse a successful verification of the same shared Dev file within one keyboard process. Leave model lifetime, download verification, opt-in, memory admission, speech detection, windowing and complete-result behavior intact.

- [x] Map the app writer and keyboard reader and establish a repeatable pre-change comparison.
- [x] Add regression checks for repeated turns and invalidation on replacement, repair, publication change, removal, corruption, file type, interrupted reads and cancellation.
- [x] Bind reuse to the verified file and publication. Keep a fresh decoder per recording.
- [x] Verify repeated-turn timing, memory pressure behavior, noisy and long speech, privacy and the full simulator suite.
- [x] Update the design record and phone test instructions. Track remaining measurements in zvukey-1un4.

## Boundaries and verification

- The app’s GigaAMInstaller and GigaAMDownloads verify the download, publish the immutable keyboard file by replacement and rotate the App Group ID through LanguageSettings. Disable and removal clear the ID. Launch fixtures use the same settings writer. Keep the file format and storage keys. The keyboard checks eligibility before capture. Its serial KeyboardGigaAM actor may remember one verified identity. A changed file or publication must never inherit a successful check. Verify with xcodebuild test -scheme HEXMobile -only-testing:HEXMobileTests/KeyboardGigaAMTests -only-testing:HEXMobileTests/KeyboardDevVerificationTests using a disposable simulator, the pinned model and synthetic speech.
- Only a consenting, eligible keyboard job may pass its successful Dev timings through KeyboardDictationFeedback to the existing local report. The app, guided comparison and manual share text read that report. Keep older reports readable and the same expiry, clearance and field restrictions. Verify with LocalDictationReportTests, GuidedDictationTests, a launch and the privacy audit.
- Compare the same audio through the current and revised Dev actor. Keep full checks on first use, the app and other models. Neither the model handle nor speech should survive a turn in the cache. Defer any retention or adaptive windows pending phone results.

## Summary of Changes

The keyboard now remembers one successful verification of an immutable GigaAM Dev file. [ADR 0014](../docs/adr/0014-gigaam-verification.md) documents the identity checks, decoder lifetime and optional timing fields. A test on the old decoder reproduced a publication change returning stale text. The current path discards that turn. Both the app installer and the keyboard on first use still check the pinned digest.

- Three runs per build reproduced the same scores on [48 short and six longer synthetic recordings](../ios/benchmark/dictation/older-iphones.md#zvukey-before-and-after). The median of the short-set medians went from 147.8 ms to 52.2 ms. First use still incurs a full check.
- Checked an installed keyboard inside a separate text app on two disposable simulators. Verified a full check followed by reuse, cancellation and same-size file replacement. The app rendered the reports in English, Russian and Simplified Chinese. The previous build read the base fields of a new report. A new reader upgraded an old report without extending its expiry.
- The full suite passed 1,910 tests with 42 conditional skips and zero failures. All 13 new tests ran. The English typing gate passed with both deterministic hashing flags and the optional LM set to 0 and 1. No optional weights were present. All 6,002 outputs, suggestion scores and metrics matched the repeat control. The first control differed on en-lower-159 as tracked in zvukey-2byw.
- Keep the model handle scoped to one recording and the existing memory gates, speech check, eight-second cap, opt-in, fallback and complete-result policy. Phone tests for stops, restarts, heat and memory remain open in zvukey-1un4. No additional keyboard model or network service is required.
