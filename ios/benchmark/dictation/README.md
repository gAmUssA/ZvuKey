# Compare Russian and English dictation

Use this simulator check when changing a speech model or its loading path.
The speech and references are synthetic. Only the local model loaders run.
The test writes aggregate results and never records or plays audio.

For English sentences spoken in a Russian voice, smaller models and
recordings up to two minutes, see [Dictation on older iPhones](older-iphones.md).
That guide includes a way to repeat the comparisons on a development phone.

## Reproduce the check

Use a Mac with the built-in Milena and Samantha voices, Python 3.12 and uv.
The alternate set also uses Daniel. Run `say -v '?'` to check availability.
From `ios/`, follow the [build and GigaAM fixture steps](../../docs/build-and-test.md#check-gigaam-with-synthetic-speech)
to prepare the project, a disposable simulator and the two verified GGUF
files. Put a local copy of the compiled
[Parakeet Ultra snapshot](https://huggingface.co/FluidInference/parakeet-ultra-coreml/tree/95eaa59a39d4394f047a4dc5cce480388a60d1b6)
in `build/parakeet-ultra`. It needs the four `.mlmodelc` directories and
vocabulary at the top level. Keep weights and WAVs outside version control.

```sh
set -eu
: "${SIM_UDID:?Set SIM_UDID to the simulator identifier}"
clips="$PWD/build/comparison"
uv run --no-project --no-python-downloads --python 3.12 benchmark/dictation/synthesize.py "$clips"
for engine in keyboard-dev gigaam-dev gigaam ultra; do
  models="$PWD/build/gigaam-fixtures"
  if [ "$engine" = ultra ]; then models="$PWD/build/parakeet-ultra"; fi
  TEST_RUNNER_ZVUKEY_COMPARE_ENGINE="$engine" \
  TEST_RUNNER_ZVUKEY_COMPARE_CLIPS="$clips" \
  TEST_RUNNER_ZVUKEY_COMPARE_MODEL="$models" \
    xcodebuild test -project HEXMobile.xcodeproj -scheme HEXMobile \
    -destination "id=$SIM_UDID" -parallel-testing-enabled NO \
    -only-testing:HEXMobileTests/DictationComparisonTests
  cat "$clips/$engine.json"
done
```

Repeat with `clips="$PWD/build/comparison-alt"` and pass `--alternate`
to `synthesize.py`. Always use the generated fixture directory. The
comparison test is off unless `ZVUKEY_COMPARE_ENGINE` is set in the test
process. A missing or incompatible model fails that run locally.

## What the scores mean

[The first set](sentences.txt) has 12 Russian utterances, 12 English,
12 Russian sentences containing English terms and 12 switches between
languages. Each line starts with a group name. A vertical bar separates
spoken segments. Milena reads the Russian and technical sentences.
Samantha reads English. The last group alternates voices, with 30 ms
of padding retained on either side of each splice where available.
The three speaking rates are 145, 166 and 188 words per minute.

[The alternate set](alternate.txt) changes the technical examples and
uses six pairs of phrases in both orders. It keeps the first 24 references,
uses Daniel for English and cycles through 179, 153 and 170 words per minute.
These splices change speaker and language at the same time. They cannot
establish accuracy for a person switching languages naturally.

Each count below is the minimum word insertions, substitutions and deletions
divided by the number of reference words. Ignore case and punctuation and
treat ё and е as equivalent. Latin matches count exact whole words without
reuse, regardless of position. Check those alongside word errors.

## Observed on the iOS 27 simulator

Each row used a fresh Debug test process with FluidAudio 0.18.5 and a
local model. The first set produced these results.

| Recognizer | Russian | English | Technical | Phrase switches | Latin terms kept | Peak increase | Median decode |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| GigaAM Dev, keyboard decoder | 0/64 | 0/78 | 9/57 | 22/90 | 6/13 | 14 MiB | 154 ms |
| GigaAM Dev, app decoder | 0/64 | 0/78 | 9/57 | 22/90 | 6/13 | 19 MiB | 43 ms |
| GigaAM Multilingual v2, app | 1/64 | 1/78 | 10/57 | 5/90 | 5/13 | 36 MiB | 120 ms |
| Parakeet Ultra | 0/64 | 0/78 | 13/57 | 27/90 | 2/13 | 62 MiB | 994 ms |

The second set checked the three distinct recognizers.

| Recognizer | Russian | English | Technical | Phrase switches | Latin terms kept | Peak increase |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| GigaAM Dev, keyboard decoder | 0/64 | 1/78 | 12/55 | 7/86 | 3/12 | 14 MiB |
| GigaAM Multilingual v2, app | 1/64 | 1/78 | 10/55 | 0/86 | 3/12 | 33 MiB |
| Parakeet Ultra | 0/64 | 0/78 | 13/55 | 25/86 | 2/12 | 62 MiB |

For phrase switches, try Multilingual v2 first. Dev takes less memory and
can run in the keyboard on supported iPhones. A one-term difference on
these small technical samples gives little reason to choose by accuracy.
Ultra remains a useful option when a writer needs more languages.

**Measurement limits.** The benchmark subtracts the process peak before
model preparation from the peak after transcription. The median measures
the 48 decode calls. Initial setup is separate. The keyboard Dev decoder
opens the model per recording. The app decoders can reuse loaded state.
Ultra uses the local FluidAudio loader and one chunk at a time. The
simulator has no real keyboard memory limit or iPhone Neural Engine.
Recheck on hardware before adjusting memory gates or changing defaults.
See [device checks](../../docs/russian-dictation-review.md#verification).

## TinyASR Lite

Run from `ios/` after [generating the project](../../docs/build-and-test.md).
Set `SIM_UDID` to a disposable iPhone simulator running iOS 26 or later.
The fixture generator uses the macOS Milena, Samantha and Lesya voices.
It writes signed little-endian 16 kHz mono PCM and never plays a sound.

```sh
set -eu
: "${SIM_UDID:?Set the simulator identifier}"
fixtures="$PWD/build/tinyasr-fixtures"
uv run --no-project --no-python-downloads --python '>=3.12' python -I \
  benchmark/dictation/synthesize.py "$fixtures" --tinyasr
revision=0b8ad96c026b90e3d47e20fa2b3d7b0c87a68239
base="https://huggingface.co/TelegramMessenger/TinyASR/resolve/$revision/models"
for model in en-ru-uk.tzf.gz silero_vad.onnx.gz
do
  curl --fail --location --proto '=https' --retry 2 --output "$fixtures/$model" "$base/$model"
done
(
  cd "$fixtures"
  shasum -a 256 -c <<'DIGESTS'
5215d4e6c90b9c119f1267862d83833ba5b6ea9c28c5df4ebefe4265e26f2f53  en-ru-uk.tzf.gz
4f4fd094f7d05a852d037c5c190c91fd2c0b87047f4f788da63ad7322e7fbc13  silero_vad.onnx.gz
DIGESTS
)
TEST_RUNNER_ZVUKEY_TINYASR_FIXTURES="$fixtures" \
TEST_RUNNER_ZVUKEY_TINYASR_DOWNLOAD=1 \
  xcodebuild test -project HEXMobile.xcodeproj -scheme HEXMobile \
    -destination "id=$SIM_UDID" -parallel-testing-enabled NO \
    -only-testing:HEXMobileTests/TinyASRInstallTests \
    -only-testing:HEXMobileTests/TinyASRRoutingTests \
    -only-testing:HEXMobileTests/TinyASRStreamTests
```

The download flag exercises the actual installer with another 35 MB transfer.
The fixture flag tests a temporary install, same-size corruption, removal,
memory pressure, truncated audio, silence and full sentences at both 16 and
48 kHz. For each sentence a second 320 ms block must start before Stop.
While a decoder is active, a second request must fail as busy. After
cancellation, a new recording must preserve five English sentences with
one second of silence between them. A 90-second recording checks both ends
of a long pause. One more frame must trigger the duration limit.
Assertions compare case-insensitive words and punctuation. All three suites
must pass with no skipped tests. Speech synthesis can vary by macOS voice
version. Keep all generated files under the ignored build directory.

A separate Mac replay used the same session settings and repeated each
fixture five times with a second of silence after each. Russian and English
kept all five phrases, ignoring case. For Ukrainian, the fourth «Привіт»
became «Привід». This is one synthetic example to check on a phone.

In a separate text app on an iOS 27 simulator, the production keyboard
accepted paced synthetic PCM through the simulator-only capture hook.
It inserted the Russian, English and Ukrainian phrases once. Cancel, hide
and changing fields discarded unfinished turns. [Check on an iPhone](../../docs/dictation.md#what-to-expect)
before drawing conclusions about the microphone, memory headroom or speed.
