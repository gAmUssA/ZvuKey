---
# zvukey-rohv
title: Evaluate PR 22 compact Ultra with the ZvuKey release setup
status: completed
type: task
priority: normal
created_at: 2026-12-24T23:12:24Z
updated_at: 2026-12-25T16:50:12Z
parent: zvukey-ount
---

## Recommendation

Keep [PR 22](https://github.com/gAmUssA/ZvuKey/pull/22) in draft. Trial it on an iPhone 12 Pro or 13 Pro with iOS 26+ and a measured keyboard limit below 131 MiB. The [5 GiB device minimum](../ios/HEXShared/MultilingualParakeetSettings.swift) excludes the SE 2/3, iPhone 11 family and non-Pro 12 and 13 including the minis. See the [RAM list](https://9to5mac.com/2023/11/18/iphone-ram-list/) and [iOS 26 models](https://support.apple.com/en-us/123705).

A 77 MiB ceiling requires the process to shrink to 29 MiB before loading. The keyboard needs 32 MiB free to capture, 48 MiB to load after stopping and 40 MiB to retain the model. Live previews are disabled. Apple Speech remains a fallback. The [prototype timings](https://github.com/gAmUssA/ZvuKey/blob/08a6f420b6b63449320772c90203d78aaba5de95/ios/docs/compact-ultra.md#evidence-and-phone-checks) include 14.31 seconds cold in a lighter Hex keyboard.

Before TestFlight, keep stock Ultra where it fits, make the asset optional and fix the build switch and status message. Verify the logged engine, peak memory, cold and immediate second use and 20 turns alternating swipe and dictation. Check cancellation, switching apps, fallback and language changes near window boundaries. No physical phone was tested. Keep zvukey-3sef open.

## Integration

GitHub reported a mergeable draft at 08a6f42 against public main 60017966 with no reviews or hosted checks. A merge preview against the local build 11 branch had one conflict in ios/.gitignore.

The keyboard requires shared storage, Full Access and microphone permission, keyboard Parakeet and a complete Multilingual download. A settings test rejected 3 GiB, 4 GiB and one byte below 5 GiB. The compact plan accepted 5, 5.5 and 6 GiB with a 77 MiB keyboard limit. It also accepted 131 MiB, where stock Ultra fits. Even a ready compact result at 77 MiB produced the stock insufficient-memory message. English only, two-language mode, GigaAM and Cohere remain separate.

The [preparation script](https://github.com/gAmUssA/ZvuKey/blob/08a6f420b6b63449320772c90203d78aaba5de95/ios/benchmark/compact-ultra/prepare.py) verified all hashes and applied both patches to FluidAudio 0.18.5. Running the actual Fastlane preparation method on the release copy dropped Folded from the project. Regenerating with `--compact-ultra` restored the opt-in build. Both uncompressed device bundles passed the unsigned Fastlane checks and binary privacy audits.

| Generic iOS Release build | Bytes |
| --- | ---: |
| Standard app | 139,803,345 |
| Compact app | 745,143,515 |
| Compiled encoder in the keyboard | 605,343,858 |
| Separate shared Ultra model directory | 632,321,910 |

## Recognition checks

Temporary simulator tests ran the keyboard's load and decode calls on synthetic 16 kHz WAVs. Each recognizer ran in its own process without hints or fallback. The compact test loaded the compiled keyboard asset with verified weights. These tests bypassed capture and the device memory and Neural Engine checks. Stock Ultra's per-clip scores matched with and without the library patches.

Word edits by set follow. Lower is better. Joined and boundary clips reuse speech.

| Set | Words | Standard Ultra | Compact Ultra | Keyboard Dev |
| --- | ---: | ---: | ---: | ---: |
| 12 Russian and 12 English short clips | 142 | 0 | 0 | 0 |
| 24 short language switches | 147 | 40 | 37 | 31 |
| 5 Russian and 5 English clips up to 62 seconds | 918 | 4 | 6 | 5 |
| 12 joined Russian, mixed and English phrases | 199 | 24 | 32 | 58 |
| Six clips at window and duration boundaries | 315 | 33 | 46 | 60 |

All three returned text for 76/76 clips. On 24 short switches, exact counts were 7, 8 and 10 respectively. Twenty-six recordings took the compact windowed path. Boundary cases included 4.8 s, one sample beyond, 5.1 s, 10 s, 30 s and 90 s. A separate case one sample over 90 s checked only duration eligibility.

## Russian voice reading English

Scored 36 request and 144 varied English fixtures read by the synthetic Milena voice, with English cleanup before accepting any suggestions. Across 1,215 words, stock Ultra had 105 exact matches, 223 word edits and 28 clips with Cyrillic. Compact Ultra had 104, 219 and 27 respectively. Real speakers still need to test this.

The strict Dev probe failed on both variants with xcodebuild exit 65. Both returned noSpeech for the same 55 non-silent clips, starting at review-092.wav. Of the 125 transcripts, 110 contained Cyrillic and 9 matched exactly. All 180 outcomes agreed across projects. Tracked in zvukey-iaf1.

## Summary of Changes

Reviewed the draft in isolated project copies. Keep it experimental for older 6 GB iPhones with small keyboard allowances. Recorded the device limits, tests and release gaps. No app code, PR, distribution or device changes.

## Verification

Both unsigned device Release builds passed. On Xcode 27.3 with the iOS 27.0 simulator, xcodebuild test for HEXMobile with parallel testing off and both deterministic hashing flags on produced the same 1,725 passes, 40 conditional skips and zero failures in each project. This included both compact budget tests, four interruption guard tests and matching results for 1,600 Russian swipe cases. The additional speech probes below ran separately.

All eight DictationComparisonTests passed with the release project's pinned dependency flags and the compact option. Six long English clips through app V2 had zero edits in 939 words. The local dependency exposed 18 warnings on lines present in the pinned library. The standard release reported none.

Four generator tests, nine padding tests, window checks, branding and privacy passed. The original checkout's source audit first found duplicate configuration files in the temporary copies. It passed after removing them. The simulator inventory and states matched the initial snapshot.

- [x] Inspect the reviewed head, build inputs, execution path and fallback.
- [x] Verify generator behavior and the staged dependency and model in isolation.
- [x] Compare the normal and compact Xcode builds and relevant tests.
- [x] Evaluate compatibility with the shipping setup, recognition and device limits.
- [x] Record the recommendation, test results and outstanding risks.
