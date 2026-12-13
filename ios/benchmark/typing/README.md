# iPhone typing benchmarks

[typing-gate.py](../../scripts/typing-gate.py) prepares and scores the same test
data as upstream Hex. Run these commands from `ios/`. Preparing the inputs needs
only Python 3. The replay needs Xcode, XcodeGen and an iPhone simulator.

```sh
python3 scripts/typing-gate.py prepare build/typing-gate
xcodegen generate
SWIFT_DETERMINISTIC_HASHING=1 TEST_RUNNER_SWIFT_DETERMINISTIC_HASHING=1 \
  python3 scripts/typing-gate.py run build/typing-gate en --destination "id=$SIM_UDID"
```

Omit `en` to replay all seven languages. The gate compares noisy taps, clean taps,
capitalization, accents and critical examples. Use `HEX_GATE_HELD_OUT` to supply
a separate evaluation set. Keep personal typing data out of Git.

## Evaluation data and attribution

Each of the seven [held-out](held-out/) gzip files contains 2,000 test sentences
from [Tatoeba](https://tatoeba.org/), under [CC BY 2.0 FR](https://creativecommons.org/licenses/by/2.0/fr/)
or CC0 where released as such. Each TSV row preserves the sentence ID, contributor
(`\N` indicates no listed owner), normalized reference, literal key hits and simulated
tap coordinates. The original generators normalized punctuation and retained the
source case. The accent supplements provide more German and Norwegian examples.

The IDs and contributors come from Tatoeba's [detailed exports](https://downloads.tatoeba.org/exports/per_language/)
of November 21, 2026 and November 22 for Polish. These are the original Hex test
splits in their original order. Keep them for evaluation only.

The [English policy cases](eval-suites/) test false corrections, missed spaces
and words that depend on context. See [typing policy verification](../../docs/typing-policy-h1.md)
for the dedicated replay command.

## Model inputs

The gate scores the bundled [keyboard models](../../HEXKeyboard/TypingModel/).
For German and Spanish it also reads `lexicons/de.valid` and `lexicons/es.valid`.
[build-modern-hextm.py](../../scripts/build-modern-hextm.py) starts from the
original English model and word list in `lexicons/` and the keyboard's `en.names`.
These source files and evaluation data stay outside the app bundle.
See the [model credits](licenses/credits.txt) and [licenses](licenses/).
