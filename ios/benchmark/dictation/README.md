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
