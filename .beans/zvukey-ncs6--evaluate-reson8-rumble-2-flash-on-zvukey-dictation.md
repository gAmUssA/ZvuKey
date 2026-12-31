---
# zvukey-ncs6
title: Evaluate Reson8 Rumble 2 Flash on ZvuKey dictation clips
status: completed
type: task
priority: normal
created_at: 2026-12-30T23:28:28Z
updated_at: 2026-12-31T00:46:46Z
parent: zvukey-5s4n
---

Assess whether Reson8 Rumble 2 Flash would improve local ZvuKey dictation, especially with limited iPhone keyboard memory. This is a local investigation. It changes no app behavior, distribution, device settings or production dependencies.

- [x] Pin releases, licenses and runtime requirements. Check offline support and the existing corpus.
- [x] Run matched recognition tests. Record quality, footprint, timing and failure cases.
- [x] Check iPhone feasibility, distinguish simulator evidence and recommend whether to proceed.
- [x] Verify the findings, source tree and tracker.

## Decision

Keep the current model choices. Rumble can run inside an instrumented simulator keyboard. Its clean English performance and automatic language detection make it worth retaining as a research option. The model loses too many language switches and Russian-voiced English words to justify a large download on older iPhones.

## Sources and method

ZvuKey build 18 at `922b9e5aa`. Tested the [official 0.5B weights](https://huggingface.co/Reson8/Rumble-2-Flash/tree/95bd5f9133a2398e5e48a98c089fe48e122bde97), [optional CTC head](https://huggingface.co/Reson8/Rumble-2-Flash/blob/95bd5f9133a2398e5e48a98c089fe48e122bde97/ctc_head.py), [GGUF conversions](https://huggingface.co/cstr/rumble-2-flash-GGUF/tree/5e5936ddbe2e5f9837d8a23ae2e01169374a58bb) and [Kaption’s Core ML conversion](https://huggingface.co/kaptionai/rumble-2-flash-ane/tree/b3fd86b7336a3b28d472bf64b454738bf3425924). All three model cards list Apache 2.0. The generic Transformers transcription helper rejected Ukrainian. The model’s chat template supported it and matched the helper for English, Russian and Auto. Inference ran locally. No real speech, microphone, playback, personal logs or remote transcription.

Use [the project fixtures](../ios/benchmark/dictation/README.md) at 16 kHz mono with both voice sets, [English review and duration cases](../ios/benchmark/dictation/older-iphones.md). Verified the PCM SHA-256, labels and references of 384 shared clips. Milena reading English stresses spelling and language routing. Performance with real accents remains unknown.

Reference run on M5 Max with PyTorch 2.16.0, Transformers 5.27.1, MPS BF16, greedy decoding and the model’s default template. All 1,278 short outputs repeated exactly. Compare automatic language selection with an explicit language provided by the fixture, including the first language on switches. TinyASR receives its language up front. Score normalized word edits with ZvuKey’s comparison rules. Lower is better.

## Results

| Engine | RU /128 | EN /156 | RU with Latin terms /112 | Switches /176 | English in a Russian voice /1,215 |
| --- | ---: | ---: | ---: | ---: | ---: |
| Rumble BF16 | 2 | 0 | 18 | 33 | 253 |
| CTC with its encoder | 42 | 2 | 76 | 49 | 1,017 |
| Q4_K | 2 | 0 | 20 | 27 | 291 |
| Q8_0 | 2 | 0 | 21 | 33 | 255 |
| F16 | 2 | 0 | 18 | 33 | 266 |
| Kaption Q5 on Mac | 2 | 0 | 19 | 19 | 256 |
| Core ML with Q4 in the keyboard | 2 | 0 | 20 | 27 | 293 |
| TinyASR Lite | 0 | 0 | 25 | 86 | 206 |
| GigaAM Dev | 0 | 1 | 22 | 33 | 1,117 |
| GigaAM Multilingual v2 | 2 | 2 | 20 | 5 | 609 |

Rumble uses auto in the first four columns and English in the last. With automatic detection on those 180 English prompts, BF16 made 625 edits and 83 outputs contained Cyrillic. Choosing English gave 96 exact prompts and one Cyrillic output. The keyboard prototype improved from 62 to 91 exact and from 53 to zero Cyrillic outputs. For example, the same “My name is Victor” clip produced “Мой нейм из Виктор.” in Auto and “My name is Victor.” in English. Earlier English-only Parakeet v2 scores matched all 180 PCM hashes and had 119 exact, 103 edits. We checked the archived error counts. That engine was not rerun.

The 12 long inputs reuse clean sentences. BF16 made 4/585 Russian and 0/939 English edits. Both native Q4 hybrids repeated 78 words after a correct 372-word English transcript at two minutes, in both modes. The low-memory native variant still peaked at 156 MiB on this standalone simulator test. Bound future trials to short windows.

## iOS experiment

Built the decoder with [CrispASR](https://github.com/CrispStrobe/CrispASR/tree/1c8cfaab997d4bec962faa0079798219f3af62b8) for arm64 iOS and Simulator, with four CPU threads. The stock mapped Q4 pilot peaked at 575 MiB. Removing eager paging from the private test loader brought the same pilot to 129 MiB. Over the short speech replay Q4 still reached 189 MiB. Standalone TinyASR Lite, Dev and Multilingual v2 reached 14, 24 and 36 MiB.

The lab copy of the Release extension used the 8-second INT8 Core ML encoder, Q4 decoder, compact vocabulary and verified TinyASR voice detector. Test files totaled 659 MB including a redundant encoder in the Q4 file. The 468 MB GGUF alone is a different configuration. Two ggml libraries share 962 symbols with incompatible tensor layouts. A separate framework exporting only two entry points kept both runtimes functional. Verified Dev on the same greeting before and after eight Rumble calls.

A separate text app exercised ZvuKey on an iPhone 17e simulator running iOS 27.0. A background test hook read fixtures from the disposable extension container. Loading the decoder after encoding, releasing it per request, limiting graph allocation and splitting long prompt processing lowered the 6–20 s run from 102.2 to 62.8 MiB. Splitting short prompts changed two English results. Keeping inputs up to 96 tokens intact restored all 792 short speech results.

With the detector the final keyboard reached 62.9 MiB on 396 automatic clips and 62.8 MiB on the medium set. Median short recognition took 199 ms after setup, including detection. The 95th percentile was 246 ms. Other programs ran concurrently, so timing is indicative. These figures are process physical footprint high-water marks. Mapped resident memory was much higher. No live recorder, physical iPhone, enforced extension budget, thermal or power measurements. The [77 MiB example](../ios/docs/compact-ultra.md) is specific to a low-memory scenario. Simulator success cannot establish eligibility. A real trial needs bounded inputs, memory checks, a no-speech gate, interrupted-load recovery, a fallback and physical-device evidence.

## Stress tests and silence

Tested 1,002 inputs with 966 distinct PCM hashes. The 438 reference cases included 396 short, 12 long and 30 silent or white-noise clips. Added 364 degraded inputs and controls, 72 short answers and fan checks, then 128 held-out cases. For 24 degraded switches at +10 dB SNR through a telephone bandpass, the keyboard made 105/176 edits and Multilingual v2 made 23/176. The artificial voices and noise provide repeatable comparisons only.

BF16 Auto produced words on two of ten silent recordings. We tried the existing 2.2 MB Silero weights before Rumble. Require two consecutive 512-sample frames above 0.5, chosen before the last 128 cases. The detector kept all 64 held-out spoken inputs and rejected 59/64 held-out non-speech clips. Five motor sounds passed. Rumble returned empty text on these. Dev produced words on all five. See the separate [false affirmation reproduction](zvukey-1otb--investigate-false-gigaam-dev-affirmations-on-backg.md).

## Verification

- A separate test app opened the keyboard on the dedicated simulator. Final replay used 996 inputs twice. All 1,700 speech outputs matched the counterpart native runs. The detector blocked 282 of 292 non-speech requests and no non-speech request produced words. The other six inputs ran outside the keyboard because they last 60–120 seconds.
- Both arm64 targets built. Replayed fixed fixtures with deterministic hashing. Python and the Swift comparison scorer agreed on all 20,966 results including repeat runs. The portable report includes 13,416 per-input outputs after omitting repeat trials. An offline verifier recomputed every aggregate group.
- XcodeGen, `python3 ios/scripts/check-jex-name.py source ios` and `ios/scripts/audit-ios-privacy.sh --source-only` passed. The HEXMobile suite passed 1,877 tests with 38 opt-in or environment skips and zero failures. No distribution binary gate. The initial Settings test selected the row but checked the wrong element type. The corrected cell check and the separate app’s keyboard switch both passed. The TinyASR verifier correctly rejected a linked copy of its pack. The replay passed with a verified regular directory.
- The self-contained report and checked archive are local at `ios/build/rumble-2-flash-test/Rumble-2-Flash.html` and `ios/build/rumble-2-flash-test/ZvuKey-Rumble-2-Flash-evidence.zip` in the primary checkout. Tested search, selection, pagination, empty sets and comparisons offline at 1,280, 390 and 320 pixels. Removed the disposable simulator, model downloads and temporary build products.

## Summary of Changes

Recorded a research decision and a reproducible Dev follow-up under the build 19 milestone. Keep TinyASR Lite for small offline packs, Multilingual v2 for switches and Parakeet v2 for English. Require a physical-device comparison with real consenting speakers before reconsidering Rumble. No app or TestFlight changes.
