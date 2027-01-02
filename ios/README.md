# ZvuKey for iPhone

**Status:** Self-built iPhone fork of [Jex](https://github.com/joelhooks/jex) and [anomalyco/hex](https://github.com/anomalyco/hex)
(`HEXMobile` host app, `HEXKeyboard` custom keyboard extension, and `HEXWidgets` Live Activity +
Control Center widget extension). For end-to-end setup, signing, and optional neural LM
(`jex-lm.bin`) extraction instructions, start with the root [`README.md`](../README.md).

Choose **Start typing** on first launch or open **Try ZvuKey** from Home.
The [practice keyboard](docs/onboarding-and-setup.md#try-zvukey) works
before you enable ZvuKey in iOS. **Use in apps → Add layouts** saves the
layouts you tried. Dictation setup can wait.

In **Keyboard → Languages**, English QWERTY, Русский ЙЦУКЕН,
[Русский (фонетика)](docs/keyboard.md#phonetic-russian) and
[Русский (транслит)](docs/keyboard.md#russian-transliteration) can all stay selected.
Choose ЯШЕРТЫ or ЯВЕРТЫ under **Layout → Фонетика** for one Cyrillic letter
per key. Use Транслит to type combinations such as `sh` → `ш`.
[Swipe typing](docs/keyboard.md#swiping-in-russian) works offline in all four Russian
layouts. It uses the same switch as English and Spanish.
[Split in landscape](docs/keyboard.md#split-in-landscape) puts a space bar under each thumb.
Under [Placement](docs/keyboard.md#placement) choose where to put the waveform,
corner hints and word suggestions on the full keyboard.

Tap [Quick Fix](docs/keyboard.md#quick-fix) in the keyboard or dictation bar
to check selected text or the sentence before the cursor. Review the change
before applying it. Russian spelling offers up to three choices. Open
**Keyboard → Quick Fix** to try examples or download the optional
[Russian grammar pack](docs/russian-grammar.md). All checks run on the iPhone.

**Dictation → [Dictation review](docs/russian-dictation-review.md)**
can offer Russian punctuation and capitalization after a local recording.
Enable **English spelling** to review English sentences that came out
partly or entirely in Cyrillic. **Developer terms** is a separate option.
All three switches start off. Tap **Review**, then **Apply** to change
text. The optional 30 MB RUPunct download adds punctuation suggestions.

For a full sentence in English, try
[**Dictation → Language and translation → English only**](docs/dictation.md#english-only).
Turn it off to return to the saved model and language. The name beside
**Undo** identifies the local recognizer that delivered the text.

[TinyASR Lite](docs/dictation.md#tinyasr-lite) is an optional 35 MB
keyboard pack for iOS 26+. Select Russian, English or Ukrainian and end
any active mic session to try it. Tap the checkmark to insert the text.

Open **Dictation → Models and downloads** for
[GigaAM Multilingual v2 and GigaAM Dev](docs/dictation.md#russian-and-english-on-device).
The containing app loads the selected model locally and returns completed
text to the keyboard through the [shared App Group](Signing/README.md).
On iOS 26+, select Dev and turn on **GigaAM Dev in keyboard (experimental)**
to use the keyboard's own recording path when memory allows.
With both downloads absent, the regular speech
settings apply.
For Parakeet Ultra on supported devices, use **Standard speech models**
and choose **Parakeet Ultra**. The
[speech comparison](benchmark/dictation/README.md) uses synthetic clips.

Dictation runs on the iPhone: Apple Speech on iOS 26+
(`SpeechTranscriber`, or `DictationTranscriber` for the languages it lacks),
FluidAudio Parakeet V2 (iOS 18+, English), and `SFSpeechRecognizer` before
iOS 26. With the standard models the keyboard dictates by itself on iOS 26+ (in-keyboard dictation), or
over the shared App Group in a warm session.
Audio stays on the phone by default. Personal builds can offer
[remote dictation](docs/dictation.md#astra-dictation) in Labs.
Configure [one or more providers](relay/providers.md),
then open **Settings → Labs → Dictation → Provider**. Enable **Remote
dictation** or the original **Astra dictation** switch. Turn it off to go
local. Changing providers also resets the opt-ins and recent phone reports.

You can turn on streaming while you speak, then enable early phrase
transcription. Early calls can include phrases you later cancel.
[Work context](docs/dictation.md#work-context) requires prompt support and raises the limit to 60 seconds.
Tap the [keyboard icon](docs/keyboard.md#where-dictation-ran) to check the
route. Diagnostics show recent attempts. ZvuKey sends content-free timing and
outcome reports to your relay and removes capture files after inference,
cancellation or failure.

This README is the map. Signing details live in [`Signing/README.md`](Signing/README.md), optional
neural LM notes live in [`NeuralLM/README.md`](NeuralLM/README.md), and each area's spec lives in
`docs/`.

## Area docs

| Doc | What it covers |
| --- | --- |
| [`docs/onboarding-and-setup.md`](docs/onboarding-and-setup.md) | First run, the setup sheet, Full Access, opening ZvuKey from the keyboard, cold start and the handoff |
| [`docs/keyboard.md`](docs/keyboard.md) | The full keyboard and dictation bar: the dictation key, auto-start, push to talk, autocorrect and the typing models, Learn how I type, Adaptive touch, Smart context autocorrect, swipe typing, languages and layouts, size and touch targets, iPhone Duo and iPad, emoji, the Dot Scope |
| [`docs/dictation.md`](docs/dictation.md) | Engines and speech models, warm sessions, styles and cleanup, dictation language, translation, live dictation (Live words), capture and audio, Action Button and Live Activity |
| [`docs/settings-and-home.md`](docs/settings-and-home.md) | Home's screen, the four Settings pages, the Labs list, and every `--snap-state` scene |
| [`docs/build-and-test.md`](docs/build-and-test.md) | Prerequisites, generating the project, the cleanup tagger's and the typing model's downloads, the emoji index, replaying real typing |
| [`docs/verification.md`](docs/verification.md) | What the simulator proves, what needs a physical iPhone, and the measured numbers behind each check |
| [`docs/testflight.md`](docs/testflight.md) | ZvuKey Fastlane checks, unsigned archive and TestFlight delivery |
| [`docs/releasing.md`](docs/releasing.md) | Upstream TestFlight process and iPad layout notes |
| [`docs/acknowledgements.md`](docs/acknowledgements.md) | Third-party data, models and their licences, shown in Settings › Acknowledgements |
| [`docs/typing-logs.md`](docs/typing-logs.md) | Record typing logs: files, NDJSON schema and events |
| [`docs/keyboard-research.md`](docs/keyboard-research.md) | Internal typing drills, zero-prose session drops, and public binary privacy gate |

## Layout

| Path | What's there |
| --- | --- |
| `HEXMobile/` | The containing app: Home, onboarding, Settings, the dictation controller |
| `HEXKeyboard/` | The keyboard extension, its dictation bar and in-keyboard dictation |
| `HEXShared/` | Shared by both: the full keyboard engine, layouts, typing models, cleanup, Dot Scope |
| `HEXActivity/`, `HEXWidgets/` | ActivityKit attributes and intents, the Live Activity and Control Center widgets |
| `HEXMobileTests/` | Unit tests, run with `xcodebuild test` |
| `AppIcon.icon/`, `Fixtures/` | Xcode icon and test resources |
| [`benchmark/typing/`](benchmark/typing/README.md), `scripts/` | Typing replays; build-time helpers for the emoji index and typing models |
| `ci_scripts/` | Xcode Cloud's post-clone step |

## Build and test

All Xcode inputs live here. See the [upstream guide](docs/upstream.md) for
bringing changes from Hex into this iPhone-only checkout.

For an iPhone build, [configure a personal project](Signing/README.md)
once. The commands below reuse it when present, otherwise they generate
a simulator project with the default `io.gamov.zvukey` prefix and no team.

Install Xcode 26+, [XcodeGen](https://github.com/yonaskolb/XcodeGen) 2.46.0+,
Python 3.12+ and [uv](https://docs.astral.sh/uv/). The first generation
fetches the pinned keyboard decoder and grammar runtime. No grammar weights
are needed to build the app.

```sh
cd ios
if [ -f .jex-personal/project.json ]; then
  python3 scripts/personal-project.py
else
  xcodegen generate
fi
xcodebuild test -project HEXMobile.xcodeproj -scheme HEXMobile -destination "id=<SIM_UDID>"
```

No CI job compiles or tests the iOS targets, so these checks run only in a local
`xcodebuild test`. The emoji index files are generated and committed: after
changing `scripts/emoji-aliases-en.txt` or the sources, run
`scripts/build-emoji-data.py`.

What each run covers, and what needs a physical iPhone, is in
[`docs/build-and-test.md`](docs/build-and-test.md) and
[`docs/verification.md`](docs/verification.md).

## Docs

Change an area doc in the same commit as the behaviour it describes. Facts that
only apply to one area belong in that area's doc; this README stays a map.
