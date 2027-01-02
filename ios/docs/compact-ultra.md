# Compact Ultra on an iPhone

[Join ZvuKey on TestFlight](https://testflight.apple.com/join/dpqkwrCE) and
install **1.0.0 (23)**. Builds 12 through 22 include the same optional
keyboard dictation trial based on [Oleg Šelajev’s draft #22](https://github.com/gAmUssA/ZvuKey/pull/22).
It starts disabled. Normal typing and your existing dictation choice are
available without downloading anything.

## Who can test

You need **iOS 26 or later and at least 6 GB of RAM**. We especially want
results from the iPhone 12 Pro, 12 Pro Max, 13 Pro and 13 Pro Max. The
[standard 12 and 13 and their mini versions](https://www.macrumors.com/2021/09/15/how-much-ram-in-iphone-13/)
have 4 GB. They cannot run this trial. The app checks the RAM reported by
iOS against a 5 GiB floor. The keyboard also has its own, much smaller
memory allowance. Even an eligible phone can run out of room.

Regular Ultra expects a keyboard limit of at least 131 MiB. When iOS
reports available memory, starting a fresh capture requires 32 MiB free.
The trial releases the recorder after Stop and checks memory again.
A fresh model load needs 48 MiB free. With a 77 MiB limit, that leaves
29 MiB for everything else at load time. The keyboard releases the model
unless at least 40 MiB remain free after a successful result. A second
turn may still be slow.

“Compact” refers to the amount of speech the encoder processes at once.
The goal is to lower peak memory use. Storage use **increases**. Keep
regular Parakeet Ultra (632 MB) and allow 2 GB free for installing the
[additional 605 MB encoder](https://github.com/shelajev/ZvuKey/releases/tag/compact-ultra-v1).
The app fetches it from the contributor's GitHub release, checks its
contents and compiles it on your phone. The keyboard uses local files.
The experiment sends no speech to GitHub.

## Enable and verify

1. In ZvuKey, complete speech setup and allow the microphone and speech
   recognition. In iOS Settings, give the ZvuKey keyboard Full Access.
2. In **ZvuKey → Dictation → Language and translation**, turn off **English only**.
   Pick a supported dictation language such as Russian or English.
   Go back to **Dictation → Models and downloads**.
   If you tried [TinyASR Lite](dictation.md#tinyasr-lite) or
   [Rumble 2 Flash](dictation.md#rumble-2-flash), choose **Off** on its
   page. Turn off two-language dictation, Cohere and remote dictation if available.
3. Open **Standard speech models**. If GigaAM is selected, tap **Use standard
   speech models**. Enable **Speech model in keyboard**. Under **Model**, select
   **Parakeet Ultra** and let it finish downloading.
4. Return to **Models and downloads** and open **Compact Ultra** under
   **Keyboard only**. Choose [Wi-Fi or mobile data](dictation.md#using-mobile-data)
   for the 605 MB encoder. Keep the app open. When
   installation finishes, turn on **Use Compact Ultra**. Installation
   alone leaves it off.
5. End any active microphone session in ZvuKey. In an ordinary Notes
   field, switch to ZvuKey and tap the waveform. Speak, tap Stop and
   look beside **Undo** within four seconds. **Only Compact Ultra counts as a
   successful trial.** Apple Speech indicates fallback. An active app
   session can still use regular Parakeet Ultra. The app's own practice
   field cannot confirm which model will run in another app.

## Phone checklist

- To compare two attempts in Notes, open the [guided dictation test](dictation.md#guided-dictation-test)
  in **Dictation → Keyboard diagnostics**. It measures the wait from Stop
  until the keyboard receives the result. Check that both reports say
  **Compact Ultra**. If you prefer to leave reports off, time each attempt
  from Stop to insertion yourself.
- No words appear while recording. A cold load can take several seconds.
  A [different keyboard prototype](https://github.com/gAmUssA/ZvuKey/blob/08a6f420b6b63449320772c90203d78aaba5de95/ios/docs/compact-ultra.md#evidence-and-phone-checks)
  took 14.31 seconds for a first result on one 13 Pro Max. ZvuKey has its
  own interface and swipe engine. We need fresh measurements.
- Speak for about five seconds and then 10–30 seconds. Try “Завтра в пять
  проверь сборку в TestFlight и напиши в Slack”. Longer turns use
  five-second windows with two seconds of overlap. Look for missing or repeated words
  in the result and check the alphabet around each language switch.
- Try 20 turns alternating typing, swiping and dictation. Cancel one turn,
  hide the keyboard, switch apps and try again. Watch for a keyboard
  restart, a request to open ZvuKey, duplicate text or an empty result.
  Over 90 seconds, under memory pressure or without Neural Engine support,
  Apple Speech can take over. After two consecutive interrupted model
  operations the keyboard can set this model aside for a day on that build.
- Compare the same phrases with **Use Compact Ultra** off. Check the
  recognizer each time. A small keyboard allowance may give Apple Speech
  as the comparison. The explicit switch also allows a comparison on
  phones where regular Ultra already fits.

Send a TestFlight report with the iPhone model, iOS version, build number,
keyboard memory limit in MiB if shown, language, recognizer label, turn
length, time to first and second result and any errors or restarts. For a
developer test, include peak keyboard footprint and available memory
before loading if measured. Omit personal text, typing logs and recordings.

For a longer hardware session, compare 4.8 and 5.1 seconds on either side
of the first window boundary. Repeat at 10, 30 and 90 seconds. Go just
over 90 seconds once to check fallback. Also speak a whole English
sentence with your natural accent. Check the text before accepting any
spelling suggestion.

**To revert**, switch off **Use Compact Ultra** and reopen the keyboard.
**Remove encoder** turns it off and removes the extra files while keeping
the regular model. Restore any language and model preferences you changed.
Remove the encoder before downgrading to a build without this settings page.

## What the simulator measured

Three runs per encoder on the same synthetic fixtures gave identical
word scores within each model. The table counts insertions, deletions
and substitutions. The subset rows overlap the total.

| Synthetic cases | Clips | Words | Regular Ultra errors | Compact Ultra errors |
| --- | ---: | ---: | ---: | ---: |
| All accepted | 76 | 1,721 | 101 (5.9%) | 121 (7.0%) |
| Short Russian or English | 24 | 142 | 0 | 0 |
| Mixed speech crossing windows | 12 | 199 | 24 | 32 |
| Window and duration boundaries | 6 | 315 | 33 | 46 |

The app-hosted test used the same file loader and decoder as the keyboard
without capture, hints, fallback or device memory and Neural Engine gates.
Both models returned text for every accepted clip. Compact used the
windowed path for 26. Across the 76 clips it made more errors on seven,
fewer on three and the same number on 66. All seven regressions occurred
on windowed clips. One additional clip, a sample over 90 seconds, was
rejected by the duration check. These results cannot establish speed or
memory use on a phone.

### English spoken by a synthetic Russian voice

We replayed 36 requests and 144 other English sentences read by the
Milena voice. We scored formatted English text before accepting any
spelling suggestion. These short clips tested the encoder without the
window joins. Each model returned text on all 180 clips and repeated
the same per-clip scores on all three runs.

| Metric | Regular Ultra | Compact Ultra |
| --- | ---: | ---: |
| Word errors in 1,215 reference words | 223 | 219 |
| Sentences matching every word | 105 | 104 |
| Sentences containing Cyrillic | 28 | 27 |

Compact made fewer word errors on eight clips, more on ten and the same
number on 162. There is no clear advantage here for accented English.
Please include a full English sentence in your phone comparison.

## Build the trial

Start from the [shared personal project](../Signing/README.md) in
`ios/`. Use the [TestFlight prerequisites](testflight.md#local-checks).
Set `SIM_UDID` to a fresh, disposable iPhone simulator for the suite.
Keep the interactive model setup on a different simulator. Several
controller tests expect the shared Ultra preference to be off. With the
preference on, a missing model can trigger background downloads.
The independent clone below stays usable when Xcode replaces its package
cache. Preparation takes Git objects at the pinned commit, applies only
the window and buffer patches, and verifies the resulting package digest.
Generated projects and the staging directory stay out of Git.

```sh
mkdir -p build
git clone --depth 1 --branch v0.18.5 https://github.com/FluidInference/FluidAudio.git build/FluidAudio-0.18.5
uv run --no-project --no-python-downloads --python '>=3.12' python -B benchmark/compact-ultra/prepare.py --fluid build/FluidAudio-0.18.5
uv run --no-project --no-python-downloads --python '>=3.12' python -B benchmark/compact-ultra/prepare.py --check
uv run --no-project --no-python-downloads --python '>=3.12' python -B -m unittest discover -s benchmark/compact-ultra
uv run --no-project --no-python-downloads --python '>=3.12' python -B scripts/personal-project.py --compact-ultra
export ZVUKEY_COMPACT_ULTRA=1 TEST_RUNNER_ZVUKEY_EXPECT_COMPACT=1
bundle exec fastlane ios verify
```

Set `TEST_RUNNER_ZVUKEY_COMPACT_DOWNLOAD=1`
to exercise the real download, verification, compilation and removal. Keep
the same build flag for signing and uploading. The notice in both products
identifies this build. The encoder stays outside the IPA.

For decoder replay, point `TEST_RUNNER_ZVUKEY_COMPACT_CASES` to a directory
of synthetic 16 kHz mono WAVs and a `fixture.json` array. Each item gives a
local filename in `file`, a `group`, the `frames` count and a `reference`
string. Leave `englishReview` absent for raw scoring. Set it to `true`
only for the English replay to score formatted insertion text before
any spelling suggestion, using letters as in the English review suite.
Include a recording longer than 4.8 seconds and no longer than 90 seconds.
Point `TEST_RUNNER_ZVUKEY_ULTRA_FILES` to the complete regular model directory.
Run the `HEXMobileTests/DictationComparisonTests` suite once without
`TEST_RUNNER_ZVUKEY_COMPACT_ARCHIVE` and once with it pointing to the pinned
ZIP. Compare `standard.json` and `compact.json`. Check the result count and
scores. Keep all local fixtures and measurements out of Git. Avoid exporting
a variable named `ZIP` for the fixture. The system zip tool reads it as
arguments and can append binaries to the fixture during an upload.

To build the ordinary configuration, unset both flags, regenerate without
`--compact-ultra` and run the checks again. The opt-in is never saved to the
signing profile. See [the design decision](../../docs/adr/0010-optional-compact-ultra-trial.md)
and [attribution](../benchmark/compact-ultra/CompactUltra-v1.txt).
