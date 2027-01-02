# Build and test

Part of [ZvuKey for iPhone](../README.md).

For device installation, [set up a personal project](../Signing/README.md) first.

Use Xcode 26+, [XcodeGen](https://github.com/yonaskolb/XcodeGen) 2.46.0+,
Python 3.12+ and [uv](https://docs.astral.sh/uv/).

After an Xcode update, finish installing its components. If compilation of
[`DotScopeShader.metal`](../HEXShared/DotScopeShader.metal) reports a missing
Metal Toolchain, run `xcodebuild -downloadComponent MetalToolchain` for that
Xcode version. The shader draws the sound meter. The keyboard's Dev
recognizer uses the CPU.

```sh
cd ios
if [ -f .jex-personal/project.json ]; then
  python3 scripts/personal-project.py
else
  xcodegen generate
fi
xcodebuild test -project HEXMobile.xcodeproj -scheme HEXMobile -destination "id=<SIM_UDID>"
```

For the same simulator suite under Fastlane and an unsigned Release archive,
see [ZvuKey TestFlight builds](testflight.md).

Tests that build a `DictationController` pass the preferences, model folders
and download stubs in
[`IsolatedSpeechModels`](../HEXMobileTests/IsolatedSpeechModels.swift). They
can run on a simulator where you have set up a speech model. They leave its
model settings and files alone and start no model download. New controller tests
need the same fixture.

## Check the app icon before a beta

Build from a clean checkout with the [waveform artwork](../AppIcon.icon/).
Compare the 120×120 `AppIcon60x60@2x.png` in the built app with the one
inside `Payload/HEX.app` in the exported IPA. Decode both images before
comparing them. The app icon and the keyboard’s dictation button have
separate artwork. Keep the IPA and extracted images outside Git.

## Try the beta on an iPhone

For build 12, run the [Compact Ultra phone comparison](compact-ultra.md)
after checking ordinary typing and dictation. Only a result labelled
**Compact Ultra** measures the experimental encoder.

1. On a clean install, tap **Start typing** before adding a keyboard in iOS.
   Check that there’s no microphone prompt or speech download. Quit, relaunch
   and open **Try ZvuKey** from Home.
2. In the [typing lessons](onboarding-and-setup.md#try-zvukey), switch from
   ЯШЕРТЫ to ЯВЕРТЫ and back before typing. Check that **в** moves from
   the bottom row to the top row and back immediately. Tap `привет` on both
   layouts. On Транслит, use backspace in the middle of a combination.
   Typing `shkola` one letter at a time should leave the swipe lesson unchecked.
   Tap **Try again** and swipe the same word. Rotate and slide on the space bar.
   In **Type symbols**, hold English `e`. Check for **Lift to type “3”** before
   lifting. Then flick down on `e` and lift. Check for `33` and two checkmarks.
   With **Number row** on, use `a` for `@`. A plain tap should leave both
   gestures unchecked.
3. In **Use in apps**, enable ZvuKey in iOS and add the layouts. In Notes,
   hold the globe key and select ZvuKey. Try typing with Full Access off.
   Earlier language choices should still be there.
4. On an upgrade from build 2 or 3, open the app normally. Check that **What’s new**
   appears once and remains available from Home. A keyboard handoff should
   go directly to dictation. Under **Keyboard → Placement**, keep the existing
   dictation side, then move the other two controls left. Reopen the app and
   keyboard. Check English hints, Транслит after `s`, corrections, swipe
   alternatives and a long press on the quoted spelling. Change the waveform
   side and repeat in split landscape. **Auto** should restore word order.
   Turn off **Show corner hints**. Check that the English labels disappear in
   Notes and practice, both shortcuts work and the Russian hints stay put.
   Disable **Key flicks**. English holds should still work. Try the insertion
   button with VoiceOver and check the saved hint position after relaunch.
5. In **Report a problem**, enter a fictional example. Turn off device and
   layout details and check the draft. Cancel it without sending. On a device
   without a mail app, check that the support address and copy action appear.
6. Voice is optional. If you set it up, verify the [GigaAM handoff](#check-gigaam-with-synthetic-speech)
   with the network off after installation. A real recording on a physical
   iPhone remains a separate manual check.

The related test classes include `KeyboardFirstTests`, `KeyboardPracticeTests`,
`KeyFlickPracticeTests`, `KeyboardHintRenderTests`, `KeyboardPlacementTests`,
`ProblemReportTests`, `SettingsHierarchyTests` and `DictationControllerTests`.

## Check the Dictation menu

Open **Dictation**. Check the app and keyboard lines against the saved
model and the current mic session. Keep a copy of the starting preferences.

1. Open **Models and downloads**. Browse Standard speech models, both
   GigaAM models, TinyASR Lite and Rumble. Compact Ultra should appear
   only in the trial build. Back should return to the same list.
   Browsing should leave the selected model, files and data permissions alone.
2. Select an installed GigaAM model, then return to **Standard speech
   models** and tap **Use standard speech models**. If you chose TinyASR Lite
   or Rumble for the keyboard, check that the choice is unchanged. Verify
   that turning it off restores the usual keyboard route.
3. With GigaAM saved, switch to French. Check that **Standard speech models**
   still shows the keyboard switch and, on supported phones, the Parakeet
   picker. A pending Ultra download should appear on Dictation and offer
   **Use mobile data** on the detail page when waiting for Wi-Fi. Switch
   back to Russian and check that GigaAM is still selected.
4. Expand **Model files**. Check both GigaAM copies and any other installed
   models. Follow **Russian grammar** and **Russian punctuation** to Quick Fix
   and Dictation review. Check the download status after returning.
5. Open the Parakeet card on Home and use Back to reach the model list.
   A translation request from the keyboard should open **Language and
   translation**. Try the microphone, formatting and vocabulary settings.
   Test dictation and keyboard diagnostics should both open from Dictation.
6. In **Vocabulary and cleanup**, start with **Custom vocabulary** off.
   Import a test word and choose to enable vocabulary. Check that the switch
   turns on and the word appears. In **Words file**, tap **Undo last import**.
   Go back and check that the switch is off and the test word is gone.
7. Check Russian and Simplified Chinese, large text and the unfolded Duo.
   With VoiceOver, listen for the current selection and preparation status.
   Restore your original choices.

For simulator fixtures, see [Settings and Home](settings-and-home.md).
The automated checks include DictationNavigationTests, ModelFileUsageTests,
SpeechModelActivityTests and SpeechModelSummaryTests.

## Check in-app dictation results

Run the DictationStatsTests and DictationTestSessionTests suites. The
[synthetic Russian check](#check-gigaam-with-synthetic-speech) exercises
both GigaAM models. The debug launch argument `--snap-state ready` gives
Home a sample transcript with **Stats**. Use a regular launch for the
physical microphone checks.

1. With an installed app model, dictate a short sentence on Home and open
   **Stats**. Check the wording and model, then close the sheet. The Home
   text and Copy action should remain available without a Play button.
2. Open **Dictation → Test dictation**. Record a phrase. Compare the
   recording length and time after Stop against a stopwatch. Check the
   app model even if you use a different model in the keyboard.
3. Play, pause and resume. Check the speaker and headphones. Disconnect
   headphones during playback and verify it stops. Repeat with a warm
   mic session and check that the next keyboard recording still works.
4. Record again, cancel while recording, then repeat and background the
   app while it transcribes. Verify no replay or test words return and
   the original Home text is unchanged. Check **Clear text** removes Stats.
5. Check a silent or very short clip and denied microphone permission.
   Check long text, Russian, larger Dynamic Type sizes and a wide window.
   The transcript must scroll and all actions must remain reachable.

## Check mobile data for model downloads

Use a disposable simulator for the two waiting screens. Launch the debug app
with `--snap-state settings-dictation-model-english-waiting --simulate-cellular`
and repeat with `settings-dictation-model-multilingual-waiting`. Check the
model, download size and **Use mobile data** in Standard speech models and on Home.
The simulation changes the connection report only. Allowing a download can
still fetch real files. Use the network fixtures in `DictationControllerTests`,
`ModelDownloadTests` and `SpeechModelIsolationTests` for offline checks.

On an eligible iPhone, use a data plan that permits the displayed size.

1. With Wi-Fi off and no earlier permission, open a waiting Parakeet
   model. Verify that turning **Speech model in keyboard** off and on
   does not authorize cellular data. Turning it off can remove the English
   model, so use a test device.
2. On Home, tap **Use mobile data**. Check that only the displayed model
   starts. Switch models. The new download should wait for its own permission.
3. Start Ultra on Wi-Fi, switch Wi-Fi off, then restore it or allow mobile
   data. Check that it resumes, including after a quick network change.
4. In **Dictation → Models and downloads**, turn off **Allow cellular downloads**.
   For GigaAM, TinyASR Lite, Rumble 2 Flash and Compact Ultra, verify **Download on Wi-Fi** waits or
   fails off Wi-Fi. Choose **Use mobile data once** and cancel. The switch
   should stay off and the retry should offer both choices.
5. Turn the switch on, close the app and reopen a different pack. Check
   that **Download** permits cellular data. Choose **Wi-Fi only** and verify
   the switch stays on. Turn it off again. Verify automatic Parakeet
   downloads still require their own permission. If iOS restricts cellular
   access for ZvuKey, confirm the app explains where to check it.

## Check Backspace on iPhone Duo

Use a fresh note with synthetic text. Keep the cursor in that note throughout
the fold and rotation checks. In **ZvuKey → Keyboard → Full**, leave
**One keyboard when unfolded** off.

1. On the cover, type `abcdefghmm` on English QWERTY. Open the Duo wide.
   Expect two space bars. Tap Backspace three times. The note should read
   `abcdefg`. Tap `m` once and delete it.
2. Rotate to the tall orientation and back. Check for one space bar when
   tall and two when wide. Repeat the taps after switching to ZvuKey with
   the globe and after switching between two text apps.
3. Hold Backspace and change the keyboard width. When the keys move, repeat
   should stop. Lift, then check that fresh taps and a fresh hold work.
   Repeat with **Delete slider** on, and on ЙЦУКЕН beside `ю`.
4. Turn on **One keyboard when unfolded**. The wide keyboard should stay
   joined. Check the same keys and restore the setting. Verify the separate
   **Keypad on both sides** choice in a number field.

`KeyboardDuoTransitionTests` covers conflicting screen and keyboard sizes,
stale touches, repeat and ordinary redraws. Simulator checks complement the
device test. Report the app, iOS version, layout and steps if a tap goes
astray. Leave out personal text.

## Check Quick Fix in a text editor

Use synthetic text and leave the microphone off. Run `QuickFixTests`,
`QuickFixCheckerTests`, `RussianLocalGrammarTests`, `RussianSpellingTests`,
`RussianPackTests`, `RussianReviewKeyboardTests` and `KeyboardPlacementTests`.
See the [pack checks](russian-grammar.md#verification)
for the opt-in archive and download tests. The
[Russian replay](russian-dictation-review.md#verification) checks both
Quick Fix and post-dictation suggestions with and without the packs.

1. With Full Access off, type `We are home. They is late.` in Notes. Tap
   **Quick Fix**. Verify that the preview contains only the second sentence
   and that the text stays put until **Apply**. Tap **Undo** and compare
   the whole message with the original.
2. Select `Они идет домой.` between two other sentences. Check that
   **×** dismisses without changes. Apply the correction and undo it.
   Repeat in landscape with split keys and the waveform on the left.
3. Move the cursor or change fields while reviewing. The old suggestion
   must never replace other text. A username field should show no Quick Fix.
4. With the on-device model available for English, try `My old phone have
   a scratched screen.` Look for **On-device model** and review the verb.
   For `Я думаю что Swift работает.`, expect a basic check and a suggested
   comma. Repeat in the compact bar and check that no recording begins.
5. In **Keyboard → Quick Fix**, choose `малако`. Switch to ZvuKey, tap
   **Quick Fix**, select `молоко`, apply and undo. Try `Она пришел домой.`
   without the pack. Both examples should work offline. Check that the field
   stays visible while switching keyboards and after applying a suggestion.
6. In a messaging app, leave `Дети играет в парк` unsent with the cursor
   at the end. Check for `Дети играют в парке` without a final period.
   Apply and undo. Repeat with just the lowercase phrase selected between
   two sentences. Keep `Дети идут в парк` and `дети играют в футбол` intact.
7. Start and cancel a download. Install the pack, then turn on Airplane
   Mode. Check `мама купил хлеб` and `Я купил красивая машина.` in both
   the practice field and another app. Look for `мама купила хлеб` under
   **Russian grammar · Proofbird** and `Я купил красивую машину.` under
   **Russian word forms**. Remove the pack. Confirm steps 5 and 6 still
   work. Record device and iOS version if the keyboard reports limited
   memory or restarts.

## Check Rewrite in another app

Run `QuickFixRewriteTests`, `QuickFixTests`, `QuickFixRewriteViewTests` and
`QuickFixPracticeTests`. Keep the mic off and use synthetic drafts.

1. With Full Access off, type `Привет! В данный момент я проверяю GitHub.`
   in another editor. Tap **Quick Fix**, then **Rewrite**. Confirm the
   preview shows only the last sentence, **Built-in phrases** and a word
   count of six becoming four. Apply and undo. Keep `Привет!` intact.
2. Select only the middle sentence of `Ready. We need the file in order
   to start. Thanks.` Compare the shorter version, apply it and undo.
   Check the spaces and both surrounding sentences. Check the source label
   with the English model available and with it disabled.
3. Test `В настоящий момент я занят.` offline and without the grammar
   pack. When Apple’s model lacks Russian support, expect the built-in
   suggestion `Сейчас я занят.` and an explanation. Check the Russian UI,
   the compact bar and a narrow keyboard at a larger text size.
4. For `Когда закончишь напиши в Slack`, check that **Rewrite** leaves the
   draft alone. **Back** must restore the comma suggestion. Test **×**,
   moving the cursor, editing the text and switching fields before Apply.
   Stale previews must never write. Verify that Incognito, a one-word
   spelling check and a dictation review have no Rewrite action.

## Check dictation review

Run `EnglishDictationReviewTests`, `RussianDictationReviewTests`,
`RussianReviewKeyboardTests` and `RussianPunctuationPackTests` with the
app tests. The fixtures cover Cyrillic spellings of English, opt-in and
revocation, delayed text delivery, Apply and both undo buttons.
[Replay English speech](russian-dictation-review.md#replay-english-speech)
to compare the original text with the English suggestions across both
app models and the keyboard Dev decoder. See the
[optional pack tests and device checks](russian-dictation-review.md#verification)
for the RUPunct files, opt-in download and Airplane Mode checks.

### Compare builds 9 and 10 on a phone

Use a blank draft in Notes or a chat app. Leave remote providers off.
Record the iPhone model, iOS version, build and the recognizer shown
after each recording. Use made-up phrases and keep only counts and
timings. Don't save audio, screenshots of chats or personal text.

1. Choose **English only** and say “Can you check the logs and send
   me the link?” three times in your normal voice. Count wrong words,
   Cyrillic substitutions and empty results. Turn **English only** off
   before testing Russian.
2. With **Review after dictation** and **English spelling** on, repeat
   with each available GigaAM model. Try “Please check the deployment.”
   If the recognizer produces mixed letters, check **Review**, dismiss
   it, then try **Apply** and **Undo** on a fresh recording. A correct
   English result needs no offer. “Дети играют в парке” and “Я проверю
   логи после встречи” should never produce an English rewrite.
3. With a cold mic, choose a warm duration, then **Off** immediately.
   Repeat during model preparation and while waiting for permission.
   After the system finishes, check that the mic stays off. A separate
   recording you explicitly requested should end as a one-shot. Try a
   fresh start after cancelling and after an interruption.
4. Check the built-in mic and a Bluetooth input. Time the first and
   next starts, then check the selected **While dictating** behavior
   and whether other audio returns after stopping.
5. In the app, dictate a minute of Russian with natural pauses, then
   repeat continuously. Switch languages in the middle. Check both
   ends of the transcript and words near the switch. Report truncated
   text, unexpected keyboard restarts or a mic that stays active.

The [compact model comparison](../benchmark/dictation/phone-replay.md)
requires a development test host. It adds no model to TestFlight.

## Build and check Rumble 2 Flash

XcodeGen builds the [CPU adapter](../Rumble/Decoder.cpp) with the
keyboard’s existing pinned transcribe.cpp source. Regenerate after an
adapter or header change. The simulator tests use the same Swift encoder,
decoder and native library as the keyboard. Normal builds and tests
require no optional speech weights.

For the real model checks, generate the project first and run the
following from `ios/`. Use a disposable simulator with at least 3 GB free.
The synthetic fixture generator uses the Milena, Samantha and Lesya
voices from macOS and writes clips without playing them. The tests read
only the Russian and English clips. They exercise installation, damage,
removal, the full decoder, both languages and memory pressure. No test
downloads anything during recognition.

```bash
set -euo pipefail
: "${SIM_UDID:?Set the simulator identifier}"
fixtures="$PWD/build/rumble-fixtures"
uv run --no-project --no-python-downloads --python '>=3.12' python -I \
  benchmark/dictation/synthesize.py "$fixtures" --tinyasr
revision=b3fd86b7336a3b28d472bf64b454738bf3425924
base="https://huggingface.co/kaptionai/rumble-2-flash-ane/resolve/$revision"
curl --fail --location --proto '=https' --retry 2 --output "$fixtures/rumble.zip" \
  "$base/kaption-ane-asr-enc8-adq5-ctx1024.zip"
(
  cd "$fixtures"
  shasum -a 256 -c <<'DIGEST'
3968dfdd27da42ca36b92a18f88b007d55c590d3b6edaec72ffefe8b539ed3a2  rumble.zip
DIGEST
)
TEST_RUNNER_ZVUKEY_RUMBLE_FIXTURE="$fixtures/rumble.zip" \
TEST_RUNNER_ZVUKEY_RUMBLE_CLIPS="$fixtures" \
  xcodebuild test -project HEXMobile.xcodeproj -scheme HEXMobile \
    -destination "id=$SIM_UDID" -parallel-testing-enabled NO \
    -only-testing:HEXMobileTests/RumbleInstallerTests \
    -only-testing:HEXMobileTests/RumbleDecoderTests \
    -only-testing:HEXMobileTests/RumbleAudioTests \
    -only-testing:HEXMobileTests/RumbleRoutingTests
```

With both fixture flags, all four suites should run without skips.
Without the archive or synthetic clips the two opt-in tests stay disabled.
For the external keyboard and phone checks, see [Rumble setup](dictation.md#rumble-2-flash).

## Build and check TinyASR Lite

XcodeGen runs [tinyasr-runtime.py](../scripts/tinyasr-runtime.py). On first
generation it retrieves the selected upstream source from GitHub and
SHA-256-pinned Rust compiler and standard library components from
`static.rust-lang.org`. It extracts them in an isolated directory and
builds static libraries for arm64 devices and the host simulator architecture.
No system Rust installation or model download is needed. Build inputs,
receipts, headers and libraries live under `ios/build/tinyasr-runtime/`.
Regenerate after any change to the pins, adapter or C header. A damaged
source cache or archive stops generation and needs to be removed first.

From `ios/`, run the following integrity checks without downloading a model.
The last three commands use a local Rust installation supporting edition 2024.

```sh
uv run --no-project --no-python-downloads --python '>=3.12' python -I scripts/test_tinyasr_runtime.py
cd TinyASR
cargo fmt --check
cargo clippy --locked --offline --all-targets --all-features -- -D warnings
cargo test --locked --offline --test panels
```

Then run the [synthetic speech tests](../benchmark/dictation/README.md#tinyasr-lite)
with the pinned English, Russian and Ukrainian pack. For the physical
keyboard, see [setup and device checks](dictation.md#tinyasr-lite).

## Check GigaAM with synthetic speech

Xcode resolves the [app package](../TranscribeCpp/Package.swift) to the
pinned transcribe.cpp binaries. Before generating the project, XcodeGen
runs `uv run --no-python-downloads --locked scripts/keyboard-decoder.py`.
It verifies the v0.6.0 source archive and builds static libraries with
Metal off and extension API checks on. CMake comes from the script lock
file. The first run needs a network connection. Later runs reuse output
under `TranscribeCpp/.build/keyboard` for iPhone and the Mac's native
simulator architecture. Regenerate after an Xcode upgrade. Both models
are optional. The normal test suite exercises
routing, silence, cancellation, corruption and local fallback without
downloading either file.

To try the smaller model by itself, follow the [Fastlane setup](testflight.md#local-checks)
and run `bundle exec fastlane ios gigaam_dev` from `ios/`. This downloads
only Dev (255 MB), dictates a synthetic Russian sentence with English
programming terms through the keyboard bridge, then removes the temporary
model and sound files. A skipped test fails this lane.

For real decoding with both models and a keyboard handoff, run the following from `ios/` on
a Mac with the Milena system voice available (`say -v '?'`). Set `SIM_UDID`
to your own disposable iPhone simulator. The two files total about 1.08 GB.
All output stays in the ignored build directory. Both voice commands write
to files and never play audio.

```sh
set -eu
fixtures="$PWD/build/gigaam-fixtures"
mkdir -p "$fixtures"
(
  cd "$fixtures"
  curl --fail --location --proto '=https' --retry 2 --output gigaam.gguf \
    'https://huggingface.co/handy-computer/gigaam-multilingual-v2-e2e-rnnt-gguf/resolve/900498822f139362454a97a487a9e9778ca57b01/gigaam-multilingual-v2-e2e-rnnt-Q8_0.gguf'
  curl --fail --location --proto '=https' --retry 2 --output gigaam-dev.gguf \
    'https://huggingface.co/alesha-pro/GigaAM-Dev-GGUF/resolve/102584fc3d286fb9bbfdffdec223141fe8000a2f/GigaAM-Dev-Q8_0.gguf'
  shasum -a 256 -c <<'DIGESTS'
7918692c4479aef98a73df426df7d0487919676880f5ce667d8c484413cfaf03  gigaam.gguf
058bf20a7e3ad2184b25178aa4ec00fcaf6f7622d4563641521d0e98f6b7448b  gigaam-dev.gguf
DIGESTS
  say -v Milena -r 145 -o greeting.aiff 'Привет, как дела? Сегодня мы проверяем русскую речь на телефоне.'
  say -v Milena -r 155 -o mixed.aiff 'Открой GitHub и запусти Docker. Потом проверь логи на сервере.'
  afconvert -f WAVE -d LEI16@16000 -c 1 greeting.aiff greeting.wav
  afconvert -f WAVE -d LEI16@16000 -c 1 mixed.aiff mixed.wav
)
TEST_RUNNER_ZVUKEY_GIGAAM_FIXTURES="$fixtures" \
  xcodebuild test -project HEXMobile.xcodeproj -scheme HEXMobile \
  -destination "id=$SIM_UDID" -parallel-testing-enabled NO \
  -only-testing:HEXMobileTests/GigaAMTests \
  -only-testing:HEXMobileTests/DictationStatsTests \
  -only-testing:HEXMobileTests/DictationTestSessionTests \
  -only-testing:HEXMobileTests/LocalSpeechCheckTests \
  -only-testing:HEXMobileTests/KeyboardDevVerificationTests \
  -only-testing:HEXMobileTests/KeyboardDevCacheTests \
  -only-testing:HEXMobileTests/KeyboardDevReportTests \
  -only-testing:HEXMobileTests/KeyboardGigaAMTests \
  -only-testing:HEXMobileTests/DictationControllerTests/testKeyboardHandoffDeliversSyntheticRussianFromGigaAM \
  -only-testing:HEXMobileTests/DictationControllerTests/testMissingGigaAMFallsBackToPreviousLocalModelWithoutRelay
```

The tests exercise both real decoders, six repetitions separated by pauses,
a language switch on the same loaded model, a synthetic microphone and the
keyboard's Stop command. The separate network test stays skipped unless
you set `TEST_RUNNER_ZVUKEY_TEST_DOWNLOAD=1`. It downloads Dev again, verifies
backup exclusion and removes the test file. Never point this setup at
personal recordings or the app's installed model directory.

Use the [speech comparison](../benchmark/dictation/README.md) to compare
both GigaAM recognizers with Parakeet Ultra. It reports word errors and
process memory in separate simulator runs.
See [Dictation on older iPhones](../benchmark/dictation/older-iphones.md)
for the smaller English and bilingual models, longer clips and device runs.
For GigaAM Dev, compare the [iPhone 13 Pro Max observations](gigaam-keyboard-reference.md)
with the [simulator verification and retention tests](../benchmark/dictation/older-iphones.md#gigaam-dev-in-the-keyboard).

For a physical phone, use the [personal build](../Signing/README.md).
Enable Full Access, leave remote dictation off, install a model and try
this in Airplane Mode.

1. From Notes, try each Russian layout and English in portrait and split
   landscape. Slide each space bar to switch. Tap in the gap and confirm
   that the field stays unchanged. On Фонетика, check for Cyrillic-only keys.
   Type `привет` on both ЯШЕРТЫ and ЯВЕРТЫ. On Транслит, try `sh zh ya`
   and check for `ш ж я`. Press Backspace once to return `я` to `ы`.
   Move the cursor to an existing `с` and type `h`. Expect `сх`.
   With **Swipe typing** on, swipe `привет` on each phonetic layout and
   ЙЦУКЕН. Swipe `shkola` then `zhuk` on Транслит.
   Verify the preview, the space between words, one-tap replacement,
   whole-word deletion and a path across the landscape gap. Turn off Swipe
   typing and check that a drag picks one key. Check a password or email
   field with synthetic input and confirm there is no gesture preview.
2. With warming and the keyboard Dev experiment off, tap Dictate, open ZvuKey and return to Notes. Check
   Cancel, then repeat and finish with ✓. Expect one insertion, no audio
   retained by the app and no lingering microphone indicator.
3. Choose a short warming interval and repeat without leaving Notes.
   Interrupt the recording, try Reduce Motion, rotate during a recording
   and confirm that an earlier result never lands in a different field.
4. Compare both models' memory use, time to first recording, background
   completion and technical names. Return to **Standard speech models**
   before removing downloads. A simulator run cannot establish those
   device limits.
5. On iOS 26+, select Dev, enable **GigaAM Dev in keyboard (experimental)**
   and end the mic session. In Notes, tap the waveform and say “Открой
   GitHub и проверь логи на сервере”. Finish with ✓. Expect one complete
   insertion with no app switch when memory permits. Check ×, a second
   recording, a 30-second passage with pauses, interruption and low memory.
   With [diagnostics](dictation.md#keyboard-diagnostics) on, compare two
   successful recordings in the same field. After a fresh installation
   expect **Full** on the first and **Reused** on the next if the same
   keyboard process survives. Compare verification, loading, recognition
   and total time. Repeat after disabling and re-enabling the experiment.
   Expect **Full** for the new copy. Check cancellation, a keyboard
   restart and a memory warning separately. Avoid sharing speech or text.
   Turn off the experiment. Confirm Dev still works through the app.
   On iOS 18, expect the original app handoff and no experiment switch.
6. While a Russian keyboard layout and GigaAM are selected, turn on
   **Dictation → Language and translation → English only**. Dictate “Can you send the meeting notes
   by Friday?” Check the label beside **Undo** and under the app transcript.
   With remote dictation off, expect Parakeet V2 when available or Apple
   Speech. If the Apple asset needs installation, finish setup in ZvuKey.
   The Russian keys should stay in place. Turn the shortcut off and check
   that GigaAM and the original language return. Repeat with the language
   menu on the waveform and the compact bar on iOS 26 or later.

## Other fixtures and optional models

The emoji index files are generated and committed: after changing
`scripts/emoji-aliases-en.txt` or the sources, run `scripts/build-emoji-data.py`
(it downloads the pinned Unicode and CLDR files, or reads them from `--sources`).

The cleanup tagger's schema-3 Core ML package (`CleanupTaggerV3.mlpackage`, ~28.5 MB)
is downloaded on demand by the host app (`CleanupV3ModelStore`, release
`model-cleanup-tagger-3`) into `Application Support/models/cleanup-v3/`; neither
`HEX.app` nor `HEXKeyboard.appex` bundles its weights.

Labs › Smart context autocorrect's typing model (`HexTypingLM.mlpackage`) is downloaded
on demand by the host app too (`TypingLMModelStore`, release `ios-typing-lm-v1`), compiled
there, and kept in the App Group's `Application Support/models/typing-lm-v1/` for the
keyboard to load; neither target bundles its weights. The simulator and the tests have no
download: `HEX_TYPING_LM_DIR` (a debug build only) names a folder to load from instead,
holding a compiled `HexTypingLM.mlmodelc`, the release's `tokenizer.json` and
`metadata.json`. With it set (`TEST_RUNNER_HEX_TYPING_LM_DIR` for xcodebuild), the opt-in
tests run against the real model: `CleanupV3Tests` checks the tokenizer against the
trainer's on every case of the exporter's `tokenizer-parity.json`,
`KeyboardRuntimeFixesTests` the model's answers against its `reference.json`, and
`RetroactiveRepairTests` the repair corpus with the model answering. `HEX_TYPING_LM_ZIP`
names the release's own zip (`HexTypingLM-38M-v1-fp16.zip`): `CleanupV3Tests` then puts it
through the installer as a download would be (its size and digest must be the pinned ones),
compiles it, loads it and asks it a word boundary and a clause. `scripts/typing-gate.py`'s
replay types with the switch on when `TEST_RUNNER_HEX_TYPING_GATE_SMART_CONTEXT=1` is set
beside `HEX_TYPING_LM_DIR`.

### Measuring keyboard latency

From `ios/`, generate the project and run the optimized tests on one simulator.
Use the same simulator, model files and build settings for both revisions.

```sh
if [ -f .jex-personal/project.json ]; then
  python3 scripts/personal-project.py
else
  xcodegen generate
fi
SWIFT_DETERMINISTIC_HASHING=1 TEST_RUNNER_SWIFT_DETERMINISTIC_HASHING=1 TEST_RUNNER_JEX_PERFORMANCE=1 \
  xcodebuild test -project HEXMobile.xcodeproj -scheme HEXMobile \
  -destination "id=<SIM_UDID>" -parallel-testing-enabled NO SWIFT_OPTIMIZATION_LEVEL=-O \
  -only-testing:HEXMobileTests/AutocorrectBenchmarkTests \
  -only-testing:HEXMobileTests/SwipeBenchmarkTests \
  -only-testing:HEXMobileTests/RussianSwipeBenchmarkTests \
  -only-testing:HEXMobileTests/KeyboardPerformanceTests
```

Run each revision three times without other builds running. Compare the median of
the three p50 values and the median of the three p95 values. Check the top-one
and top-three counts, clean false positives, retype results and ordered output
checksums before interpreting the timings.

- `HEX-BENCH-TAP` times the space tap that commits a word.
- `HEX-PR2-SWIPE` times one decoded gesture.
- `ZVUKEY-RU-SWIPE` tracks the first and first three choices and decode time
  for 400 synthetic gestures per [Russian layout](keyboard.md#swiping-in-russian).
- `JEX-PERF context` prepares the growing sentence at each word boundary in a batch.
- `JEX-PERF completions` filters a batch of prefixes of one to six letters.
- `JEX-PERF next-word` predicts three words at one boundary. It skips when the
  optional language model is absent.

These measure software work in milliseconds. Screen refresh and physical touch
latency require separate measurements on a phone.

### Replaying real typing

`TypingReplayTests` runs converted swipe or tap recordings through the live key plane,
Swipe typing or Spatial autocorrect, and spacing. Prefix runner variables with
`TEST_RUNNER_` (`HEX_SWIPE_REPLAY`, `HEX_TAP_REPLAY`, optional `HEX_REPLAY_LIMIT` and
`HEX_REPLAY_OUT`):

```sh
TEST_RUNNER_HEX_SWIPE_REPLAY=/path/swipes.json xcodebuild test \
  -project HEXMobile.xcodeproj -scheme HEXMobile -destination "id=<SIM_UDID>" \
  -only-testing:HEXMobileTests/TypingReplayTests
```

See [`benchmark/typing-replay/README.md`](../benchmark/typing-replay/README.md) for the
JSON schemas, scoring metrics, public datasets, and `convert.py` commands.
