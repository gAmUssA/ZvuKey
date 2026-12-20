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

## Russian swipe dictionary

The extension and the app preview read `ru-swipe.hextm` from the bundle.
Its internal language is `ru`. The separate filename keeps gesture data
out of tap correction, adaptive touch and dictation hints. The app never
downloads the source archives. No microphone or network access is required.

To reproduce the file from `ios/`, use Python 3.10 or later and the
[Russian 2023 news archive](https://downloads.wortschatz-leipzig.de/corpora/rus_news_2023_1M.tar.gz)
from the Leipzig Corpora Collection. Save the archive outside Git.

```sh
mkdir -p build/ru-swipe
python3 -B scripts/build-russian-swipe.py "$HOME/Downloads/rus_news_2023_1M.tar.gz" \
  --output build/ru-swipe/ru-swipe.hextm
cmp build/ru-swipe/ru-swipe.hextm HEXKeyboard/TypingModel/ru-swipe.hextm
python3 -B scripts/test-build-russian-swipe.py
```

The [builder](../../scripts/build-russian-swipe.py) verifies SHA-256 before
reading an archive. It normalizes Cyrillic text, keeps punctuation and
script changes as word-pair boundaries, and drops rare capitalized-only
news terms. Conversational counts come from Tatoeba contributors'
[Russian CC0 export](https://downloads.tatoeba.org/exports/per_language/rus/)
of 19 December 2026. The checked-in `lexicons/ru-cc0-counts.tsv.gz` keeps
only repeated words and pairs, excluding common exercise names. These
counts have 48 times the weight of news occurrences. The public export
rotates, so rebuilding uses the saved counts. To regenerate those counts,
pass `--refresh-cc0 /path/to/rus_sentences_CC0.tsv.bz2` with the pinned
snapshot. Do not substitute the full Tatoeba export, which has different
licence terms. See [source credits](licenses/credits.txt).

[Message words](../../scripts/ru-extra-words.tsv) have minimum counts.
[Synthetic phrases](../../scripts/ru-chat-phrases.txt) each count as 200
messages. The HXTM v3 writer keeps 170,000 words and the highest-scoring
pairs that fit in 3,600,000 bytes. On Cyrillic layouts `й` has its own key,
`ё` follows `е` and `ъ` follows `ь`. Транслит uses the Latin spellings of
the same words. Signs require no extra stroke. When several spellings fit,
the decoder considers up to eight paths per word and offers it once.

### Measuring Russian swipe recognition

Follow the [optimized test commands](../../docs/build-and-test.md) with
`RussianSwipeBenchmarkTests`. The test replays 20 synthetic messages,
100 word positions per layout with one centered trace and three drifting
traces. Each gesture uses the intended preceding word, even after a miss.
The Latin paths are written independently of the tap rules. The report
includes misses, ordered candidate checksums and median and 95th-percentile
decoder time. It measures the software running on the test destination.
Use the [phone checklist](../../docs/build-and-test.md) for touch feel,
split gestures, settings and real-field behavior.

On the iPhone 17 simulator with iOS 27.0, three optimized runs produced the
same ranked candidates. Each row gives the per-run counts and the median
of the three timing measurements for each percentile.

| Layout | First choice | In first three | p50 | p95 |
| --- | ---: | ---: | ---: | ---: |
| ЙЦУКЕН | 396/400 | 400/400 | 0.891 ms | 1.857 ms |
| ЯШЕРТЫ | 388/400 | 400/400 | 0.801 ms | 1.737 ms |
| ЯВЕРТЫ | 391/400 | 400/400 | 0.865 ms | 1.854 ms |
| Транслит | 392/400 | 400/400 | 1.603 ms | 4.706 ms |

These numbers describe this fixture and the decoder alone. For example,
the centered path for `окно` on both phonetic layouts favored `оно`.
The benchmark does not measure accuracy with human fingers or the delay
between lifting a finger and seeing text in another app.
