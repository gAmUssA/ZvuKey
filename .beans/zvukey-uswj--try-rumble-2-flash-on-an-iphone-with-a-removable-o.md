---
# zvukey-uswj
title: Try Rumble 2 Flash on an iPhone with a removable offline pack
status: completed
type: feature
priority: normal
created_at: 2026-12-31T02:41:33Z
updated_at: 2026-12-31T03:53:09Z
parent: zvukey-5s4n
---

Turn the simulator research in zvukey-ncs6 into an opt-in on-device experiment. Keep the existing defaults and privacy settings.

- [x] Confirm the runtime, distribution terms, model sources and memory constraints.
- [x] Check the decoder against synthetic short Russian, English, mixed and no-speech cases.
- [x] Add verified install, explicit selection, limits, local retry and removal. Never ship weights.
- [x] Verify integration in the simulator, including an external text field and clean installs.
- [x] Document the tradeoffs and track physical-device validation separately.

The iOS simulator replay produced complete results on 822 supported short clips (468 exact after normalization). No text on 114 short noise clips. It refused 24 Ukrainian clips and all 42 over-length clips including 32 long noise controls. The follow-up replay produced 300 speech outputs and rejected 160 non-speech clips. These are decoder results on synthetic audio, excluding Apple fallback.

The iPhone 17e simulator downloaded the pack, cancelled a transfer, removed damaged files and reinstalled. The actual extension inserted the expected Russian and English phrases in a separate text host. It left both fields empty after a fan, cancellation, a field change or dismissal. A nine-second clip tried local Apple Speech, which failed in the simulator. The keyboard reported the limit and inserted nothing. The peak for a Debug extension was about 70 MiB. The full simulator run passed 1,900 tests with 38 skips and no failures.

## Summary of Changes

Added a removable, opt-in Rumble 2 Flash experiment for Russian or English messages up to eight seconds. The keyboard uses the pinned CPU decoder and Core ML encoder after Stop. The download leaves the model off. No weight or recording ships in the app. See [replay results](../ios/benchmark/dictation/rumble.md), [phone instructions](../ios/docs/testflight.md#try-rumble-and-gigaam-dev-in-build-19) and the [decision record](../docs/adr/0013-rumble-keyboard.md). Physical-device testing, including Apple fallback and memory pressure, is tracked in zvukey-1un4.

## Candidate review

- [x] R1. Reject truncated or inconsistent WAVs before any local retry.
- [x] R2. Detect repeated runs inside the answer, including longer periods.
- [x] R3. Check memory after loading the encoder and before prediction.
- [x] Verify the revised candidate and document the synthetic Dev test selection.

All 24 focused tests passed with real speech packs and no skips after the three fixes. A short or truncated WAV cannot reach the Apple retry. Tests cover a nine-word loop, an interrupted loop, normal doubled words, a warning before prediction, pressure during CPU decoding and a complete same-language fallback. The GigaAM fixture command includes the Dev noise suite.
