# Experimental compact Ultra keyboard

Opt-in personal builds can try a fixed 5-second Parakeet Ultra encoder on iOS 26+ devices with a small keyboard memory budget. This is a local keyboard experiment for the problem described in zvukey-3sef. The regular project, downloaded app model and signing profile stay in place. No speech data is needed to prepare a build.

## Prepare a separate build

Use the normal [personal setup](../Signing/README.md) with a shared App Group first. The standalone keyboard cannot see the downloaded model. From the repository root, with Git, curl and Python 3 available, run

```sh
work=$(mktemp -d)
git clone --depth 1 --branch v0.18.5 https://github.com/FluidInference/FluidAudio.git "$work/FluidAudio"
curl -fL https://github.com/shelajev/ZvuKey/releases/download/compact-ultra-v1/CompactUltra-Encoder.zip \
  -o "$work/CompactUltra-Encoder.zip"
python3 ios/benchmark/compact-ultra/prepare.py --fluid "$work/FluidAudio" \
  --encoder "$work/CompactUltra-Encoder.zip"
python3 ios/scripts/personal-project.py --compact-ultra
```

The staging script verifies the 605,290,144-byte [encoder release](https://github.com/shelajev/ZvuKey/releases/tag/compact-ultra-v1) by SHA-256 before extraction and verifies each of the three expected files. It checks out FluidAudio 84f3724aa6fd7b53cb90360270acdf0276665fb4 in a temporary clone and applies the two numbered patches. Keep the generated specs, package and weights local. Staging is one-time. Move ios/build/compact-ultra aside to replace it. Repeat staging after a project spec or dependency change.

Use the HEXMobile scheme and check for Folded.mlmodelc inside HEXKeyboard.appex. The opt-in project uses the patched local ASR package for all FluidAudio clients. Only the keyboard bundles the encoder. Run the normal personal-project.py without the flag and rebuild to roll back. A clean checkout needs no new downloads for a normal build.

Select Multilingual in the app, complete its Ultra download and keep keyboard Parakeet enabled. The preprocessor, decoder, joint, vocabulary and completion check still come from the normal app store of models. Turn off English only, two-language mode, GigaAM, Cohere, remote dictation and any warm app session for this comparison. Grant Full Access and microphone permission. Use a normal text field. The stock app may still display its conservative capacity estimate. Confirm the engine in the local keyboard probe log.

## What changes and why

- The stock 131 MiB limit estimates combined capture, decode and margin. Only the staged build can use a downloaded multilingual choice below that estimate. Preserve the device RAM, user preference, language, complete-model, interruption, memory warning and Neural Engine checks. Apple Speech remains the local fallback. No layout hint is injected into the recognizer.
- Skip prewarming WebKit and the model for this path. Skip live speech previews and retire the owned capture page after stop. Cold loads wait 350 ms, plus 650 ms if tight. Require 48 MiB available to start loading and cancel below 12 MiB. Core ML may finish a synchronous allocation before cancellation takes effect.
- Load the bundled encoder first and inspect the same model for Neural Engine placement. The CPU frontend still takes 240,000 samples. The patches fill its cached buffer directly, zero its unused tail and slice mel data using actual strides. Encoder frames fall from 1,501 to 501 and attention steps from 188 to 63.
- Use recorded frame count for duration. Above 4.8 s, process one WAV in overlapping disk-backed windows. Reserve context and hop alignment within 5 s, then use FluidAudio's timestamp merge with 2 s overlap and one worker. Keep the 90 s limit and the existing decode headroom check of 24 MiB plus 0.125 MiB/s.
- Reset temporary buffers after decoding. Keep the model only with at least 40 MiB free, allowing 32 MiB for fresh capture plus extra typing headroom. This threshold is more conservative than the prototype. Evict on failure, pressure or warning. Cleanup and cache release can lag behind a turn. Inspect the second attempt separately.

## Evidence and phone checks

The precursor on an iPhone 13 Pro Max with a measured 77 MiB keyboard ceiling reached about 46 MiB sampled process footprint. Recognition after stop took 14.31 s cold, 0.65 s after a cached reload and 0.35/0.27 s on two resident turns just over 5 s. These were different phrases with a lighter capture surface. Neural Engine allocations were accounted separately. ZvuKey retains its own swipe engine and UI. These numbers are reference observations, with no speed or stability guarantee for this port.

1. Compare ordinary and compact builds on the same phone. Type and swipe before every dictation. Test a fresh install, immediate second turn and 20 consecutive turns. Record engine, available headroom before load, sampled peak, warnings, termination, cold time and median/p95 stop-to-insert. Check for unexpected handoff, empty text or duplicate insertion. Keep audio and typing logs private.
2. Exercise 4.8, 5.1, 10, 30 and 90 seconds, plus over-limit. Put English terms inside Russian speech across boundaries. Check dropped endings, repeated words and language accuracy separately.
3. Exercise cancellation, hiding, interrupted jobs, memory warning, missing assets, denied access and switching engines. Verify English only, Dev, protected fields, relay consent, normal Apple fallback and audio cleanup. Recheck the app decoder with the local dependency.
4. Run CompactUltraBudgetTests and KeyboardParakeetKillGuardTests alongside the [normal iPhone tests](build-and-test.md). The Python padding and window checks in ../benchmark/compact-ultra model buffer arithmetic independently of Core ML.

## Weight provenance

Adapted from [Moondream Parakeet Ultra](https://huggingface.co/moondream/parakeet-ultra/tree/73175eb7aeb0d82f1e2a6b53b3aabc10a90bcd0b), derived from NVIDIA Parakeet TDT 0.6B v3, [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). Preserve attribution on redistribution. The conversion uses 8-bit palettes per 16 output channels for eligible matrices, FP16 for smaller tensors and precomputed relative-position projections across 24 layers. Folding reduces our 8-bit weight file from 630,718,080 to 604,712,064 bytes. The stock affine weights are 594,211,328 bytes. The memory experiment targets live activations and overlapping allocations.

For conversion research copy eight.py and fold.py from ios/benchmark/compact-ultra into an isolated working directory. Place the pinned model.safetensors in ../ultra with SHA-256 c9608f36d0ab956c14bfcc525479b0746b3b42a56f6949ec85c14eb7466717dc. The original Linux ARM64 environment used Python 3.11, torch 2.8.0, numpy 2.2.6, safetensors 0.8.0, coremltools 9.0 and protobuf 7.37.0. Run python3 eight.py, copy eight.safetensors to small8.safetensors and run python3 fold.py Folded. This uses a private MIL writer and random manifest IDs. Rebuilt packages need separate validation and will not match the release checksum.
