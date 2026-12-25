---
# zvukey-oc02
title: Choose English dictation quickly and show the recognizer used
status: completed
type: feature
priority: normal
created_at: 2026-12-23T23:14:27Z
updated_at: 2026-12-25T16:50:05Z
parent: zvukey-i610
---

Build 9 should identify Parakeet V2 and Ultra, offer an English-only shortcut for Russian speakers and show the engine that actually handled the recording. Research smaller on-device options for older iPhones before selecting a new model. Preserve local defaults, consent, safety and existing settings.

- [x] Trace selection, capture, result delivery and fallback. Establish baseline checks.
- [x] Clarify the model UI and add the English shortcut with tests.
- [x] Report the actual recognizer on successful dictation across keyboard and app routes.
- [x] Evaluate smaller models for older phones and document measured limits and recommendations.
- [x] Run regressions, inspect the real UI and verify the final change.

## Boundaries and verification

- Dictation Settings, the waveform language menu and the compact language tray write one optional English-only preference through LanguageSettings. Existing language picks exit it. App preparation, warm handoff, keyboard model planning, the shared Apple speech picker and the language menus read that preference. The default stays off. Keep the original language, GigaAM selection, model files and consent intact. Run xcodebuild test for DictationLanguageTests, DictationSSOTTests, GigaAMTests, DictationControllerTests and targeted preset coverage.
- KeyboardTranscription and DictationController capture the recognizer that completed decoding. The local capture and warm bridge producers attach a closed optional recognizer ID to KeyboardResult and KeyboardSnapshot. The full strip, compact surface and app transcript consume it independently of relay status, review and Undo. Preserve delivery from older builds and omit unknown IDs. Run xcodebuild test for KeyboardBridgeTests, AstraStreamTests, DictationControllerTests and result presentation coverage.
- The simulator study reads only pinned public artifacts and synthetic fixtures. It writes numeric scores outside Git. No shipping weight, minimum OS, memory gate or new dependency. Both deterministic 2,000-sentence baseline replays passed at 4.05% word errors with 18 tests each. The optional typing model is absent.

Delivery also covers the keyboard hiding or being interrupted. KeyboardLocalDictation holds a finished result, recovers an interrupted recording, or holds text completed after dismissal. All three paths use the same optional model ID as the app snapshot, read by automatic insertion and Paste dictation. Preserve the existing field checks and expiration. Check KeyboardBridgeTests and DictationRecognizerTests.

The settings and both keyboard menus offer English only. A cached Parakeet V2 is eligible, with Apple Speech handling English if V2 is unavailable. Turning it off restores the previous choice. Focused controller and preset tests passed, including a synthetic app GigaAM result. Tapped the row in the Russian UI on the small simulator and verified off, on and off again.

The recognizer ID now travels with direct, warm, delayed and manually pasted results. An on-device fallback retains the relay reason. A remote result omits a local model. The badge keeps Undo and Review separate in both button placements. After correcting a narrow tap-target overlap, 96 focused tests passed. Verified the app, compact bar and small full keyboard in the simulator, including Russian Undo beside Review.

Test boundary for repeating the small-model study. The existing synthetic English generator writes review.json and numbered WAVs. DictationComparisonTests will read only the 180 request and varied prompts for two explicit English engine IDs, load existing local Core ML files and write the usual aggregate JSON alongside the clips. Existing 48-clip workflows retain their inputs. Run the comparison on both English models, the legacy synthetic GigaAM fixture and failure-path tests.

Device study boundary. A local benchmark helper will read the existing 48 synthetic WAVs and standard references and join 12 clips per language into six test lengths with two pause patterns. DictationComparisonTests will accept those fixed file names only for explicit long-ru or long-en comparisons. Scores retain existing fields with numeric peak resident memory and available headroom to complement the footprint. Include a local-only Parakeet Redux option. The device uses the app's Documents folder in a development test target. Validate with uv pytest, the original multi-language test, the two English tests, the app and keyboard Dev runs and invalid shapes. The app binary gets no model, fixtures, file importer or test hooks.

Delayed result boundary. DictationController and KeyboardLocalDictation capture the local recognizer or validated relay display name at completion. The app and extension pass an optional name with the existing snapshot status, and keep the status and name when they hold a result. The badge and app transcript must ignore unknown IDs or malformed names, preserve local fallback information and avoid looking up the next provider for a completed recording. Keep out credentials, provider IDs, hosts and endpoints. Check via DictationPresetTests, DictationRecognizerTests, KeyboardBridgeTests, DictationStateMachineTests, AstraProviderTests and AstraStreamTests.

Research reproducibility. DictationComparisonTests also reads the same local Ultra or Redux files through explicit English-hint variants. The existing aggregate report gains only the time for the first clip and the count of clips containing Cyrillic. Exercise the no-hint controls, both variants and invalid sets. This changes neither the production language routing nor model eligibility.

Older-phone follow-up. Measure the first and repeat runtime caches in our disposable simulator. Compare the current Russian reader against shorter windows using the same synthetic speech with different pauses, including technical terms and language switches. Use the shipping weights as a control, no live audio or third-party recordings. Keep the extra experimental readers and measurements outside the shipping targets.

Test the portable 110M packages inside the disposable simulator host. A temporary experiment verifies the pinned files, compiles one component at a time and runs the same six English length probes through the local comparison decoder. Keep input, measurements and experimental code out of the shipped app. Compare the numbers with the same weights compiled on the Mac.

The Kirinki-110M publisher reports using CPU-only ASR in an iPhone 11 Pro app. Test its three local ASR components without the edit model. Add a test-only parakeet-110m-cpu mode to DictationComparisonTests so a development phone can compare CPU and default compute with identical files. Preserve production plans and validate missing files, language sets and paired decodes.

Independent research control. Try the public TinyASR 0.1.0 EN/RU/UK pack on the Mac against our existing synthetic fixtures, using isolated pinned sources and no new project dependency. Report accuracy and memory separately from iOS simulator results. Keep GPL artifacts out of the repo and the app. Review license and device requirements before any future distribution.

The first extended probe changed the reader recommendation. Eight-second Dev windows raised word errors on mixed clips. In a temporary comparison, scan 10 ms energy frames first, preserve GigaAMSegments pause boundaries and cap only long spans. Use the same synthetic recordings and six English controls. Compare against both unchanged readers before recommending a phone trial. Treat simulator Core ML caches separately from download size.

A second launch created duplicate Core ML cache files in the simulator for the default compact model. Repeat with weights staged in Documents, record the data-folder stability and compare CPU-only with the normal compute request over three launches. Keep simulator storage separate from device estimates.

The comparison now includes two Russian-only Alpha Cephei Zipformer2 exports on the Mac. The separate sherpa-onnx 2.0.4 program uses the same synthetic clips, word scoring and memory measurements as the TinyASR controls. Keep ONNX artifacts and runtime outside the app. Xcode moved the test app container on each run, so also compare three launches without reinstalling via a temporary simulator host using the same FluidAudio objects. Track cache growth separately from the model size.

For a follow-up on older hardware, prepare a separate local Xcode experiment. It reads only the synthetic tests, compact English and Russian model files and existing iOS frameworks. It reports aggregate word errors, load time and process memory. No production target, microphone, upload or signing. Check the simulator, an unsigned iPhone compile and a clean rebuild.

The optional benchmark now also needs a processor check. DictationComparisonTests is the sole writer of the local aggregate JSON files. Add a neural memory reading to its existing checkpoints and an explicit plan-only replay for the English encoder with and without the Neural Engine. Use the same cost weights in the standalone lab. Human readers use phone-replay.md. Existing output names, default test modes, the app and the keyboard stay compatible. Verify missing inputs, cost accounting, simulator replay with compiled files and a negative CPU control.

Recorded 506 completed research processes and 52,362 synthetic decodes. The 6-bit English 110M export (86.0 MB) had 163 edits in 1,215 words on one short run. V2 had 103. Keep V2 and the Apple fallback. Keep GigaAM Dev for mixed speech. In three fixed-window experiments with 1,857 words, the 8 s reader increased Dev errors from 149 to 220. Paused optional repeat runs to prioritize the beta after the user reported limited time. Each reported sample count reflects the completed data. The phone guide includes CPU controls, a separate processor plan and the current installation and memory limits. No device measurements or new shipping models.

Release check found an intermittent wrong error from the existing SpeechModelInstall stall test. StallWatch publishes the first outcome to the app and keyboard download callers. It cancelled the worker before recording a stall, so the worker could publish CancellationError. Claim the stall or caller cancellation under the existing lock first, cancel outside it and then resume the awaiting client. Verify SpeechModelInstallTests, StallWatchTests, retries and the full host.

Checked the real simulator UI in English, Russian and Simplified Chinese, including compact and full keyboards, both badge positions, switching back to Dev, review and Undo. Both plan replays passed. The simulator exposed 2,722 operations but no Neural Engine estimate. The broad run passed 1,690 cases with 17 conditional skips and found one timeout race. After the fix, the focused run passed 40 tests and all five timeout and cancellation cases passed 10 consecutive iterations each. Source branding, privacy, nine Python tests, 44 relay tests, four streaming checks and the changed-code diagnostic comparison passed. Record the final exact-commit results on the PR.

## Summary of Changes

Added a reversible English-only dictation shortcut and the name of the recognizer that supplied each result. Preserved model files, typing layout, Apple fallback and relay consent. Fixed stalled downloads reporting cancellation before fallback. Documented synthetic comparisons and added opt-in development-phone replays. Keep current production models until hardware trials support a change.
