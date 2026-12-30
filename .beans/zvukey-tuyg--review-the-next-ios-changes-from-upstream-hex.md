---
# zvukey-tuyg
title: Review the next iOS changes from upstream Hex
status: completed
type: task
priority: normal
created_at: 2026-12-24T07:15:20Z
updated_at: 2026-12-30T03:36:07Z
parent: zvukey-7gjd
---

Use the repository’s upstream sync skill to review Hex changes since the last recorded revision.

- [x] Record the reviewed range and select useful keyboard, microphone and recognition changes. Explain skipped items.
- [x] Preserve the iPhone-only tree, Russian layouts, private configuration boundary and local fallback.
- [x] Establish the unmodified iPhone baseline. No change was adopted, so before/after typing and speech comparisons remain conditional on a port. Track the German baseline separately in zvukey-agrx.

## Review on 2026-12-30 UTC

ZvuKey `75d6f107a` contains [Jex main](https://github.com/joelhooks/jex/tree/a665894a07f16b3890be0d0f57e83f5d99ed2f74). The [Hex dev comparison](https://github.com/anomalyco/hex/compare/e8393fe68e734dcf801d2290cc7f8949717fa79e...bf4eb50ef86d25837b3ef297fa9e8443cc233bea) starts at the December 20 import guide checkpoint. Of 154 commits, four touched the iOS tree and none changed the shared paths listed in the guide. Only the delete slider landed after the December 23 fetch at `3eb05cff3`. No iOS recognizer, inference or audio capture update surfaced.

| Pick | Hex change | Reason |
| --- | --- | --- |
| First for build 18 | [Done during microphone startup](https://github.com/anomalyco/hex/pull/4368) · `cec123dda` | Accept a quick second tap during local keyboard capture on both keyboard sizes. Keep the current startup state for app-backed capture until it can honor a queued stop. Keep the dots still until audio arrives, announce startup to VoiceOver and keep the spinner during transcription. Local dictation already queues a stop for up to 750 ms awaiting the first audio. This would change the controls without accelerating recognition. |
| Prototype later in Labs | [Delete slider](https://github.com/anomalyco/hex/pull/4823) · `846793391` | ZvuKey already deletes and restores words while dragging Backspace. The useful additions are visual feedback and restoring the initial press when reversing. Protect field contents and preserve split keyboard gestures. |
| Hold | [Toolbar](https://github.com/anomalyco/hex/pull/4370) · `6c816951f` | The bar competes with Quick Fix, Fix Layout and dictation controls. Its text undo history checks secure entry alone. Keep protected fields and Incognito isolated. Consider the hide-keyboard action separately. |
| Hold | [Live correction](https://github.com/anomalyco/hex/pull/4351) · `0cb9243f7` | Rewrites words before space. The decoder requires a matching tap model. FullKeyboardSettings.swipeModel loads ru-swipe.hextm for gestures alone. There is no bundled Russian tap model. Hex reported fewer errors before space, but after space the error rate on its recorded sample rose from 1.76% to 1.90%. Compare against both ZvuKey scoring paths before adoption. |

## Compatibility evidence

- `git rev-list --left-right --count upstream/main...75d6f107a` returned 0 and 204. The three other public Jex branch tips are also ancestors. The four Hex changes touch 47 distinct iOS paths. No other platform needs importing.
- `git apply --check --index` rejected each iOS diff on its own. To reproduce the conflicts independently, set `c` to a row’s hash and run `git merge-tree --write-tree --merge-base="$c^" --name-only --no-messages 75d6f107a "$c"`. The Done button conflicts only in HexKeyViews.swift and docs/dictation.md. The slider, toolbar and live correction conflict in 14, 12 and 8 files respectively.
- KeyboardLocalDictation.swift handles stopRequested on first audio and times out after 750 ms. The warm path stores just the latest command in KeyboardBridge.swift. A second command can supersede an unread start. DictationController.swift polls every 100 ms and cancels an opening job on Stop (lines 1219–1264). KeyboardBridgeTests already expects an early warm stop to return to idle.
- The full keyboard already initializes doneButton.isPrimary and handles split placement. Preserve those choices. Port both recording controls and the KeyboardBridgeTests expectation for starting. Check KeyboardLocalDictation.stop() and stopWarmDictation() independently for a quick stop before first audio, silence, repeat taps, cancellation and interruption. Cover cold GigaAM Dev and TinyASR, warm dictation, VoiceOver and both waveform positions.
- A standalone Swift probe ran the [slider’s restoration calculation](https://github.com/anomalyco/hex/blob/8467933910fdfcb1afd032365726f7f039d72e74/ios/HEXShared/FullKeyboard/DeleteWordSwipe.swift#L94-L100) on eight synthetic inputs. With a saved «Привет», a visible «Приве» yields «т», but unavailable context yields all of «Привет» for insertion. The logic treats nil as empty. This can duplicate text. The probe evaluated the Swift calculation in isolation. Reproduction on a phone remains unconfirmed. Capture only a confirmed delete, bind restoration to the original field and known deletions, abort on lost context, and suppress previews for protected fields and Incognito. Ignore a second finger while the slide owns Backspace. Exercise Cyrillic, transliteration, emoji, split layout, retargeting and hold-to-repeat. DeletedWordsView also expects the tools bar that ZvuKey lacks.
- No product or guide change. `git diff --quiet 75d6f107a -- ios/`, source branding and source privacy passed. The first privacy run required generating the project in the new worktree. After `cd ios && xcodegen generate`, `ios/scripts/audit-ios-privacy.sh --source-only` passed from the repo root.

## Open proposals

- Borrow the package assertions from [keyboard launch tests](https://github.com/anomalyco/hex/pull/1646) separately. Fastlane already checks the service, IDs and versions. Both existing unsigned build 18 archives passed a direct plist check including XPC!, HEXKeyboard.KeyboardViewController, ASCII capability, the open-access request and multilingual primary language. Assert ZvuKey’s `mul` and configured bundle prefix in place of the PR’s en-US and fixed Hex ID. No CI import required.
- [Duo cover margins](https://github.com/anomalyco/hex/pull/4871) affect horizontal spacing on the folded cover display. They do not address the iPhone’s top gap. [Keyboard-initiated downloads](https://github.com/anomalyco/hex/pull/2400) address the English Parakeet V2 download. Preserve explicit model choice and downloads. This does not change GigaAM or TinyASR capture.
- The useful, independent part of [the same PR](https://github.com/anomalyco/hex/pull/2400/files) is measuring internal and compressed memory. ZvuKey’s KeyboardProbeLog.memory already samples processMemory() at first audio and stop. A Swift 6 extension-only type check of both fields on that exact helper passed for arm64 iOS 18 and Simulator. Keep the counters debug-only and compare repeated TinyASR runs on older hardware. This gives no memory saving by itself and cannot collect TestFlight readings.

## Verification

The first `xcodebuild test` exited 65 before tests because a command-line warning override conflicted with FluidAudio’s `-suppress-warnings`. The project defaults compiled, then the new simulator failed to launch the runner on first boot (exit 65). After `xcrun simctl bootstatus "$sid" -b`, the same binaries passed `xcodebuild test-without-building` with scheme HEXMobile on an iPhone 17 simulator. Both deterministic hashing variables were set. The result bundle reported 1,846 passed, 46 skipped and zero failures. Skips included opt-in real model, audio, rendering, replay and benchmark cases. The startup, early stop, opening handoff, swipe deletion, Russian layout and protected-field tests passed.

The run covers ZvuKey at `75d6f107a`. A future port needs the full suite again, deterministic typing comparisons with and without the optional LM, synthetic speech checks and an iPhone smoke test. This review performed no device tests or TestFlight operations.

## Summary of Changes

Reviewed the four merged iOS changes and checked open proposals. Recommend early Done for keyboard capture, launch checks for both archives and debug memory counters for older phones. Keep the slider experimental until context loss is safe. Leave the import checkpoint unchanged until code is selected and ported.
