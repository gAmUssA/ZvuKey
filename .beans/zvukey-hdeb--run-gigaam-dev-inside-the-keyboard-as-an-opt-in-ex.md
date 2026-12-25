---
# zvukey-hdeb
title: Run GigaAM Dev inside the keyboard as an opt-in experiment
status: completed
type: feature
priority: normal
created_at: 2026-12-20T20:56:26Z
updated_at: 2026-12-25T16:49:52Z
parent: zvukey-q5ly
---

Deliver local short Russian dictation with the downloaded Dev model and preserve warm sessions and the existing app fallback.

- [x] Share verified Dev weights and build a CPU-only keyboard runtime.
- [x] Integrate capture, budget and recovery, consent, accessibility and localized help.
- [x] Exercise the release path with synthetic speech and verify privacy, packaging and regressions.
- [x] Document the experiment and TestFlight checks.

On an iPhone 17 simulator, the actual keyboard in a separate UIKit field consumed a synthetic 64,037-frame Russian/English recording through the existing debug capture page. The app stayed closed. UI tests verified exactly one GitHub phrase and the final Russian server reference. Peak process footprint was 62.7 MiB. The first 50 focused app tests passed, including a 32-second Dev recording, opt-in, revocation, cancellation, memory refusal and corruption. Physical microphone and iOS memory limits still require a phone.

## Summary of Changes

Added an opt-in, CPU-only GigaAM Dev decoder to the iOS 26+ keyboard. The app shares a verified copy on request. The keyboard checks capture and memory, uses bounded audio windows, inserts once and keeps explicit app handoff available. Updated Settings, What’s New, privacy checks, model notices, tests and setup instructions.

With Xcode 27.3, 1,561 iPhone tests passed with 18 optional skips. All 25 research tests and 15 project, privacy and decoder script tests passed. Source and simulator binary privacy and branding checks passed. No new SwiftLint findings. Verified the full keyboard in another simulator app with synthetic speech, including Done, Cancel, low memory and left placement. Also verified Russian opt-out removes only the keyboard copy and leaves both keyboard modes waiting for a tap before handoff. Dev substituted «логин» for «логи» once. Check real microphone capture, substitutions and memory on physical iPhones in TestFlight.
