# Replay the older iPhone comparisons

See the [results and proposed phone checks](older-iphones.md) for what to measure.

Run from `ios/` on a Mac with Xcode, uv and Python 3.12. Start with
the [standard 48 clips and GigaAM files](README.md#reproduce-the-check).
All runs read local files. Use the ignored `build/` directory.
The benchmark uses synthetic speech and writes aggregate
numbers. It never plays audio.

## Prepare the English model

For the compact model, take the three packages named below and
`vocab.json` from the
[6-bit export](https://huggingface.co/OpenVoiceOS-Model-Exports/parakeet-tdt-ctc-110m-coreml-6bit/tree/075e47ba57bb0798a97ab27db700d83592a593c4)
of [NVIDIA’s English model](https://huggingface.co/nvidia/parakeet-tdt_ctc-110m).
Point `packages` at their directory. The TDT decoder uses the joint
decision step. It needs no separate CTC head. Compile once outside
the timed test. The Python step checks the ten source files against the
reference download and maps tokens to their original indices.

```sh
set -eu
: "${packages:?Set packages to the folder containing the three .mlpackage directories and vocab.json}"
model="$(mktemp -d "$PWD/build/english-110m.XXXXXX")"
uv run --no-project --no-python-downloads --python 3.12 python - "$packages" "$model" <<'PY'
import hashlib, json, pathlib, sys
root, target = map(pathlib.Path, sys.argv[1:])
sources = ["mel_encoder", "decoder", "joint_decision_single_step"]
files = [root / "vocab.json"]
for name in sources:
    files.extend(p for p in (root / f"parakeet_{name}.mlpackage").rglob("*") if p.is_file())
digest = hashlib.sha256()
for file in sorted(files, key=lambda p: p.as_posix()):
    with file.open("rb") as stream:
        digest.update(hashlib.file_digest(stream, "sha256").digest())
if len(files) != 10 or digest.hexdigest() != "b4b1d17b7b9b59fbd61ab654d4e9fb56f3514a00fb3d5bae8f02e3aaa79679dc":
    raise SystemExit("Expected the pinned 6-bit packages and vocabulary in a clean directory")
tokens = dict(enumerate(json.loads((root / "vocab.json").read_bytes())))
(target / "parakeet_vocab.json").write_text(json.dumps(tokens))
PY
compile_component() {
  xcrun coremlcompiler compile "$packages/$1.mlpackage" "$model"
  mv "$model/$1.mlmodelc" "$model/$2.mlmodelc"
}
compile_component parakeet_mel_encoder Preprocessor
compile_component parakeet_decoder Decoder
compile_component parakeet_joint_decision_single_step JointDecision
printf '%s\n' "$model"
```

## Use Kirinki-110M

For [Kirinki-110M](https://huggingface.co/FeanorLabs/Kirinki-110M/tree/1235d822bffaca1bba101d70e9e6ca458c9191cf/coreml)
use only `Preprocessor.mlmodelc`, `Decoder.mlmodelc`,
`JointDecision.mlmodelc` and `parakeet_vocab.json` from `coreml/`.
Set `model` to the directory containing these four entries. They total
76,351,764 bytes. FluidAudio accepts the included list of 1,024 tokens.
Use the same 110M commands below. Skip the optional cleanup model.
Keep Kirinki and the 6-bit export in separate clip directories or move
each report before switching weights.

## Measure recognition in the simulator

The comparison also accepts the compiled directories from
[Parakeet V2](https://huggingface.co/FluidInference/parakeet-tdt-0.6b-v2-coreml/tree/ee09c569f73759e6d44c9bd16766f477b2b36d39),
[110M](https://huggingface.co/FluidInference/parakeet-tdt-ctc-110m-coreml/tree/9bc92ead6e8f17eca92a869fd578ae76842b82ba)
and [Redux](https://huggingface.co/FluidInference/parakeet-redux-coreml/tree/8c5ef97a29cd120dc76b354b3f22b7fec3b486f9).
Each needs its vocabulary and model directories at the top level. Use
`app-v2`, `app-110m` or `app-110m-cpu` for the actual ZvuKey file decoder
and its default chunk settings. The CPU variant requests CPU-only
execution. The test loads models from the supplied directory. The app
still owns the download, memory checks and fallback. Verify those
separately. Use `parakeet-v2`, `parakeet-110m`, `parakeet-110m-cpu` or
`parakeet-redux` for the earlier single-worker comparisons. Use the
[pinned Ultra files](README.md#reproduce-the-check) for multilingual checks.

```sh
set -eu
: "${SIM_UDID:?Set SIM_UDID to a disposable simulator}"
: "${model:?Set model to the compiled 110M directory}"
target="$SIM_UDID"
standard="$PWD/build/comparison"
review="$PWD/build/comparison-review"
uv run --no-project --no-python-downloads --python 3.12 benchmark/dictation/english_review.py "$review"
uv run --no-project --no-python-downloads --python 3.12 benchmark/dictation/lengths.py "$standard"
compare_speech() {
  TEST_RUNNER_ZVUKEY_COMPARE_ENGINE="$1" \
  TEST_RUNNER_ZVUKEY_COMPARE_SET="$2" \
  TEST_RUNNER_ZVUKEY_COMPARE_MODEL="$3" \
  TEST_RUNNER_ZVUKEY_COMPARE_CLIPS="$4" \
    xcodebuild test -project HEXMobile.xcodeproj -scheme HEXMobile \
    -destination "id=$target" -parallel-testing-enabled NO \
    -only-testing:HEXMobileTests/DictationComparisonTests
}
compare_english() {
  compare_speech "$1" repeat-en "$2" "$standard/lengths"
  compare_speech "$1" review "$2" "$review"
  compare_speech "$1" long-en "$2" "$standard/lengths"
}
compare_english app-110m "$model"
compare_english app-110m-cpu "$model"
# When the compiled V2 directory is available, run the same three checks.
if [ -n "${v2:-}" ]; then compare_english app-v2 "$v2"; fi
compare_speech gigaam-dev long-ru "$PWD/build/gigaam-fixtures" "$standard/lengths"
compare_speech keyboard-dev long-ru "$PWD/build/gigaam-fixtures" "$standard/lengths"
```

The first compact configuration allows the CPU and Neural Engine. Use
the CPU-only configuration as a control. `repeat-en` accepts only the
three app decoder IDs. It reads `long-en.json` and decodes
`en-paused-6.wav` six times with the same loaded model and fresh
decoder state. Compare `decodeMS.run-1` with the median of runs 2–6.
Check the processor plan separately after timing. This loads only the
combined preprocessor and encoder component. Use this mode with a
110M engine ID.

```sh
compare_speech app-110m plan "$model" "$review"
compare_speech app-110m-cpu plan "$model" "$review"
```

Each `<engine>-plan.json` lists the number of operations, the number
with a positive cost (`weighted`) and sums for the estimated cost.
When `hasNeuralEngine` is true, `total` is positive and `unknown` is
zero, divide `neural` by `total` for the estimated fraction of work
that prefers the Neural Engine. Otherwise record the share as unknown.
The simulator cannot tell whether a phone will actually use its Neural
Engine. Keep the same version of the weights for the pair.

Use `cases` with `parakeet-redux`, `ultra`, `gigaam`, `gigaam-dev` or
`keyboard-dev` for the bilingual check. An explicit set writes
`<engine>-<set>.json` beside its clips. Copy each report before repeating
a run. Try `ultra-english` or `parakeet-redux-english` with `review` to
repeat the English hint using the same Ultra or Redux weights. Without
an explicit set, English configurations read `review.json` and others
read `cases.json`. The filename is then `<engine>.json`.

The [comparison test](../../HEXMobileTests/DictationComparisonTests.swift)
reports startup, first decode and median decoding times in milliseconds.
`scores` groups `exact`, `edits`, `words`, `empty`, `clips` and
`cyrillicClips` (at least one character in U+0400 through U+04FF). Subtract
`baselineBytes` from `peakBytes` and divide by 1,048,576 for MiB.
Compare `checkpoints.before`, `ready`, individual lengths and `after`.
Peak values are cumulative. A zero `available` reading means unknown.
`decodeMS` gives the elapsed time per length. In a transcription report,
subtract `checkpoints.before.neural` from `checkpoints.ready.neural` to
estimate the change in neural memory at load, in bytes. A small increase
can be inconclusive. Compare it with the separate processor plan.

## Test on a development phone

Use a clean development host with the same signing identity throughout.
Install that host through Xcode first. The test target maps the literal
value `documents` to `Documents/ZvuKeyStudy/model` and
`Documents/ZvuKeyStudy/clips` inside the host’s sandbox. Use the
`compare_speech` function above. The example stages the compact model
and both English sets and retrieves the reports. A simulator run verified
the Documents paths. The device copy commands still need a paired
development phone.

```sh
set -eu
: "${DEVICE:?Select the paired development phone}"
: "${APP_ID:?Set the development host bundle ID}"
: "${model:?Set the compiled 110M directory}"
: "${review:?Set the review directory}"
: "${standard:?Set the comparison directory containing lengths}"
stage="$(mktemp -d "$PWD/build/device.XXXXXX")"
cp -R "$model" "$stage/model"
mkdir "$stage/clips"
cp "$review"/review-*.wav "$review/review.json" "$stage/clips/"
cp "$standard"/lengths/en-*.wav "$standard/lengths/long-en.json" "$stage/clips/"
xcrun devicectl device copy to --device "$DEVICE" \
  --domain-type appDataContainer --domain-identifier "$APP_ID" \
  --source "$stage" --destination Documents/ZvuKeyStudy
: "${PHONE_UDID:?Use the Xcode destination ID for that phone}"
target="$PHONE_UDID"
for engine in app-110m app-110m-cpu; do
  for corpus in repeat-en review long-en plan; do
    compare_speech "$engine" "$corpus" documents documents
    report="$engine-$corpus.json"
    xcrun devicectl device copy from --device "$DEVICE" \
      --domain-type appDataContainer --domain-identifier "$APP_ID" \
      --source "Documents/ZvuKeyStudy/clips/$report" \
      --destination "$stage/$report"
  done
done
```

For V2, stage a clean copy with its own compiled files as `model` and
run `app-v2` with `repeat-en`, `review` and `long-en`. Record the phone
model, OS, cache state, available memory, first and repeated timings
and any interruption, thermal warning or termination. Keep personal
audio, transcripts and device identifiers out of the reports.
For Russian, stage the original GGUF files as `model`, use `long-ru`
and compare `gigaam-dev` with `keyboard-dev`. Remove the trial folder
or discard the test host after collecting the numbers.
