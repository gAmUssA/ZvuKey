---
# zvukey-1otb
title: Investigate false GigaAM Dev affirmations on background noise
status: completed
type: bug
priority: high
created_at: 2026-12-31T00:31:12Z
updated_at: 2026-12-31T03:03:14Z
parent: zvukey-5s4n
---

Build 18 at `922b9e5aa`. During the Rumble evaluation (zvukey-ncs6), the shipped `KeyboardDevAudio.transcribe` with `GigaAMDecoder.recognize` returned «Да.» for an artificial fan with no speaker. All 24 confirmation recordings returned «Да.». A false affirmative can change the meaning of a message. This is a simulator decoder result on synthetic WAV files. The full capture and insertion path on an iPhone remains unverified.

## Reproduce

1. Generate 16 kHz mono float64 Gaussian noise with NumPy 2.6.0 `default_rng(100).normal(size=16000)`. Use a fresh generator per recording.
2. Use SciPy 1.18.1 `sosfilt(butter(3, [70, 1100], fs=16000, btype="bandpass", output="sos"), x)`. Multiply by `0.75 + 0.25 * sin(2π * 0.6 * t)` at sample times starting at zero.
3. Set RMS to 0.017, multiply by 32768, round to nearest and cast to little-endian Int16. The headerless PCM SHA-256 is `c1d198dc755cb268343645cd732761493d4cbcbaf99980aa51c7a1a2173760b6`. Save as mono PCM WAV.
4. Run the local keyboard Dev route on that file. Expect no speech. Repeat with seeds 100 through 107 at 1, 3 and 8 seconds each. Keep all inputs synthetic. Never play a recording.

Across four synthetic suites, Dev produced words on 66/146 non-speech clips. Multilingual v2 and TinyASR Lite produced none. An offline check using two consecutive 32 ms frames with Silero speech probability above 0.5 would have left five Dev false positives. All five were motor sounds in the held-out set. A blanket ban on «Да.» would also discard valid dictation.

## Acceptance

- [x] Reproduce in the shipped path including keyboard capture guards, with deterministic fixtures for fan, motor and intermittent noise.
- [x] Verify that genuine short confirmations and quiet speech in Russian and English survive. Include Russian-voiced English from zvukey-iaf1.
- [x] Compare suppression, availability without other packs, simulator memory and time. Preserve the offline no-speech retry path. Track the required lower-memory iPhone comparison separately in zvukey-1un4.

## Summary of Changes

GigaAM Dev checks changes in relative energy, voicing and spectral balance before each local decode. A noise-only window contributes no text. A genuine decoder failure still cancels the entire transcript. No Rumble or TinyASR download is needed. The signal check does not depend on the predicted text. Multilingual v2 keeps its original path.

On the iPhone 17e simulator three runs each gave no words on all 146 synthetic controls, including all 24 fan confirmations. All 856 speech outputs matched build 18 exactly, including mistakes and empty outputs. The app path also rejected all 146 controls. Another 300 speech tests included trimmed prompts and synthetic fans at +12, +6, 0 and −3 dB signal to noise. No transcript changed. Another 160 controls produced 150 false results before the check and zero with it. These sets guided the thresholds. They cannot estimate real-world accuracy.

The standalone keyboard replay on 384 matched short cases peaked at 23.6–23.7 MiB vs 23.5 before. Median time per clip was 41.7–48.6 ms vs 52.1 before across separate runs on a busy host. This is not a speedup claim. The production WAV writer and real Dev model also passed the simulator regression without the TinyASR pack. Phone checks remain in zvukey-1un4.
