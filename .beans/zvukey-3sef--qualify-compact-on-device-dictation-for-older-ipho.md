---
# zvukey-3sef
title: Qualify compact on-device dictation for older iPhones
status: todo
type: task
priority: high
created_at: 2026-12-24T07:16:16Z
updated_at: 2026-12-25T16:50:17Z
parent: zvukey-60c7
---

The 86 MB Parakeet 110M export missed more words than V2 in the initial simulator study. The keyboard checks and the app fallback must remain independent.

- [x] Exercise the candidate through the app’s actual decoder path and compare with controls. Keep experimental weights out of release targets.
- [x] Prepare a reproducible comparison for older phones, including first use, repeated runs, response time and memory.
- [ ] Measure real hardware and English spoken with a Russian accent before deciding on a tester release.

## Contract and verification

Local synthetic fixtures and independently provisioned model files feed DictationComparisonTests. The app decoder produces in-memory text and the test writes aggregate measurements for the operator. Keep release downloads, model selection and memory gates unchanged. Verify with xcodebuild test -scheme HEXMobile -only-testing:HEXMobileTests/DictationComparisonTests, with each candidate and control isolated in its own process.

## Simulator evidence

The app and benchmark share ParakeetFileDecoder and the app's standard FluidAudio configuration. Only the test target accepts app-110m, app-110m-cpu and app-v2. The 86 MB 6-bit model scored 101/180 sentences with 163 edits versus V2 at 119/180 and 103 edits. On 939 words of long English speech, that was two edits versus zero. Both compact compute configurations agreed. Each passed the repeated short-clip, review, long and separate plan checks. The plan cannot measure Neural Engine use here. The existing V2 Core ML shape diagnostic appeared during loading, as in the build 9 control. All 192 V2 decodes completed.

Keep V2, Apple Speech fallback and the existing memory checks. See ios/benchmark/dictation/older-iphones.md for the exact method and results. A physical phone is still needed for actual startup, available memory, heat, power, keyboard stability, accent accuracy and fallback. The simulator lacked local Apple en-US and ru-RU speech assets.

## Repeatable phone comparison

The simulator successfully ran the app sandbox procedure in ios/benchmark/dictation/phone-replay.md. Both compact configurations matched all scores for six repeated decodes, 180 short English cases and six long recordings. The two processor plans matched the direct fixture runs as well. The remaining device transfer and hardware measurements need a paired phone. Keep personal audio and model files out of the source tree.
