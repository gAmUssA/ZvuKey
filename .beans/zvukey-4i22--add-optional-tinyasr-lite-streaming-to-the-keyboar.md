---
# zvukey-4i22
title: Add optional TinyASR Lite streaming to the keyboard
status: completed
type: feature
priority: normal
created_at: 2026-12-30T00:42:43Z
updated_at: 2026-12-30T02:22:38Z
parent: zvukey-7gjd
---

Offer the opt-in TinyASR Lite (Experimental) keyboard model for build 18. Use the measured file-backed layout and explicit Russian, English and Ukrainian selection. Preserve existing defaults and local safeguards. The preceding simulator study is zvukey-cdfp.

- [x] Map the settings, install, build, keyboard routing and cleanup contracts and establish the baseline.
- [x] Build and test a pinned file-backed runtime from source for the app and keyboard.
- [x] Implement verified installation, removal and explicit language settings.
- [x] Integrate bounded local streaming, safe finalization, result diagnostics and fallback.
- [x] Update documentation, attribution, architecture decision and build notes.
- [x] Run source gates, tests with real models and synthetic speech, simulator UI and unsigned device build.
- [x] Verify the final committed changes and record remaining phone checks.
- [x] Check the protected email field and keep the warning legible in the compact bar.

## Verification plan

The app alone publishes the local model, layout-specific cache and explicit keyboard preference. XcodeGen builds the pinned C ABI for both processes. The keyboard feeds one decoder from the PCM writer’s committed frames. The existing result pipeline, diagnostics and guided test consume the final result and recognizer ID. No capture, selection or access defaults change. Verify with native tests, the app and keyboard scheme, synthetic speech and both typing replays.

The two baseline runs on 8a875cf6 passed the 2,000-sentence English replay at 4.05% noisy WER, plus the real-thumb gate. The optional LM file is absent.

Four Rust storage tests and three Python build tests passed. A clean XcodeGen download selected only runtime sources. Both static libraries linked with extension checks and iOS 18 as minimum. The simulator app passed 10 recognizer tests with project warnings treated as errors.

The six installer tests ran with both real fixtures and the public download. App UI validation exercised Download, Off and all three choices and confirmed the shared selection. The app remains the only installer and initial opt-in. The keyboard's existing language controls may update an enabled selection without changing the usual language.

The focused routing run passed 51 tests, including all TinyASR cases with the pinned public download and synthetic speech at 16 and 48 kHz. Two GigaAM fixture tests needed a separate local model. The streaming worker processes blocks before Stop, drops partial events, and only hands final words to the original field. Silence and cancellation never retry.

Added the installation and simulator test instructions, ADR 0012, third-party notices, localized What's New and draft English/Russian Build 18 tester notes. Replayed the documented Lite fixture run with a real download and synthetic bilingual plus Ukrainian audio. All 13 tests passed with no skips.

Both deterministic typing runs passed with 4.05% noisy WER and unchanged top-three suggestions. One capital in a name differed between the two baselines. Both modified runs matched the lower of the two. The expanded simulator suite passed 1,870 tests with 19 opt-in skips. The subsequent 48 focused tests also passed, including a 90-second pause fixture, damaged-model recovery and a Ukrainian sample in the guide. On the disposable iPhone simulator all nine full-keyboard host checks and both guide picker sizes passed. The guided sample does not change the recognizer language. A Release iOS build with signing off passed the binary privacy audit.

## Summary of Changes

Added opt-in TinyASR Lite for one of Russian, English or Ukrainian at a time. The app installs and verifies the optional pack. The keyboard processes committed audio blocks and returns only a final result to the original field. The usual recognizers and warm sessions keep their existing settings. The compact bar puts all three choices before its other shortcuts. The guided test now includes a Ukrainian sentence.

All 73 focused tests passed with the committed code, real weights and generated speech. The compact bar switched from Ukrainian to English to Russian and inserted exactly one phrase into the separate simulator app. The report identified TinyASR Lite. Scrolling revealed English once and translation. No audio was played. Both typing gates, the source and device-build privacy checks, the runtime tests and the relay checks passed.

Keep this experimental. On physical iPhones check mic permission, a cold keyboard, 3–90 second messages, repeated use, battery, heat, memory pressure and interruptions in airplane mode before widening access. Compare Russian-accented English, capitals after pauses, Ukrainian homophones, names and mixed speech. The simulator cannot establish phone limits. Signing, TestFlight distribution and phone acceptance remain separate from this change.


The full suite passed 1,873 tests with 19 opt-in skips. On an iPhone SE simulator the compact bar rejected an email field before capture, left text and the previous local report unchanged, and showed the shorter warning in full. All seven routing tests passed after the copy adjustment.
