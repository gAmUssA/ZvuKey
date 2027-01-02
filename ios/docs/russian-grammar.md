# Russian Quick Fix

Open **ZvuKey → Keyboard → Quick Fix**. Tap an example to put it in the
practice field. Switch to the ZvuKey keyboard, tap **Quick Fix** and compare
the suggestion. Only **Apply** changes the text. You can also check text in
another app. See [word choices and Undo](keyboard.md#quick-fix).

| Try this | Look for | Available |
| --- | --- | --- |
| `малако` | `молоко` | Built-in spelling |
| `чесный` | `честный` among the choices | Built-in spelling |
| `Она пришел домой.` | `Она пришла домой.` | Basic rules |
| `Мне нужно три билет.` | `Мне нужно три билета.` | Basic rules |
| `Встреча через две дней.` | `Встреча через два дня.` | Basic rules |
| `У нас сабака и три кот.` | `У нас собака и три кота.` | Basic rules |
| `Я надеюсь что мы успеем.` | `Я надеюсь, что мы успеем.` | Basic rules |
| `Кто нибудь это видел?` | `Кто-нибудь это видел?` | Basic rules |
| `Дети играет в парк` | `Дети играют в парке` | Basic rules |
| `письмо была отправлена вчера` | `письмо было отправлено вчера` | Basic rules |
| `Мы говорили о новый проект.` | `Мы говорили о новом проекте.` | Basic rules |
| `Мне нужна твой помощь.` | `Мне нужна твоя помощь.` | Basic rules |
| `Я взял синяя ручка.` | `Я взял синюю ручку.` | Basic rules |
| `вчера дети гулял в парк` | `вчера дети гуляли в парке` | Basic rules |
| `после работа` | `после работы` | Basic rules |
| `Пришли два ссылка` | `Пришли две ссылки` | Basic rules |
| `Когда закончишь напиши в Slack` | `Когда закончишь, напиши в Slack` | Basic rules |
| `мама купил хлеб` | `мама купила хлеб` | Proofbird |
| `Я купил красивая машина.` | `Я купил красивую машину.` | Basic rules or pack word forms |
| `я уже проверил новая версия` | `я уже проверил новую версию` | Pack word forms |

For a shorter message, tap [**Rewrite**](keyboard.md#shorten-a-message)
after a manual check. Try `В данный момент я проверяю GitHub.` →
`Сейчас я проверяю GitHub.` This uses a built-in phrase and works
without the grammar pack.

### On the phone

Tap **Download 102 MB** for the optional grammar pack here or in
**Dictation → Models and downloads → Russian grammar**. Choose Wi-Fi only
or allow mobile data. Keep the app open for the download. Allow 300 MB of
free space for installation. The pack occupies about 160 MB afterwards.
You can cancel the download or remove the installed pack on the same page.
Spelling and basic checks continue to work without it.

For suggestions immediately after speaking, see
[Dictation review](russian-dictation-review.md). It has its own switches
for Russian punctuation, English spelling and developer terms. The
grammar pack is for manual Quick Fix requests.

For the extra grammar checks, use one short Russian sentence. You can start
in lowercase and skip the final period. Quick Fix keeps the initial case
and any final `.`, `?` or `!` in its suggestion. Names in the middle,
mixed scripts, digits, emoji, unusual punctuation or spacing can keep a
sentence out of the tagger. If you see **Basic checks only**, follow the
hint or select a shorter phrase. A suggestion may address just one error.
For example, the keyboard may leave `Я вчера ходить в магазин.` unchanged.
Check a single misspelled word by selecting just that word.

### What stays local

- The keyboard never sends a Quick Fix request over the network. It checks
  the field before reading the selection or the exposed sentence. It does
  not start dictation, use the relay or record the text in a history.
- Only the app fetches the [public pack](https://github.com/gAmUssA/ZvuKey/releases/tag/ru-grammar-v1)
  from GitHub. The transfer uses an ephemeral session. The app verifies the
  ZIP and each file, excludes the staging directory from backup and installs
  all six files plus a fresh receipt in the shared `ru-grammar-v1` directory.
- The keyboard has [read access to the shared container](https://developer.apple.com/documentation/uikit/configuring-open-access-for-a-custom-keyboard).
  Quick Fix on the full keyboard works without Full Access. A missing
  container, limited memory or a removed pack leaves the basic checker
  available. If verification fails, remove the pack and download it again.

### How a check works

`RussianSpelling` ranks edits to one 4–22 letter word with the existing
`ru-swipe.hextm` frequency table and the Russian iOS spelling dictionary
when available. Up to three choices can appear. Word and basic rules run
before the optional tagger. The installed indexes can also protect known
words and check a simple adjective and noun pair. For a direct object, the
checker needs a subject pronoun and a transitive verb. One time expression
can come before the verb or after the object. It changes the endings only
when both words have one matching form. This check can run even when
there is too little memory to load Proofbird.

`RussianLocalGrammar` handles a fixed set of count forms, verb and
pronoun agreement, prepositions, spelling and clause boundaries. Only
the comma rules also run during dictation review. Mixed Russian and
English can use these punctuation rules. The word-form rules require
Russian text. [The comparison with SAGE](russian-dictation-review.md#grammar-comparison)
tracks accepted corrections and changes to already correct text separately.

For short messages, `RussianAgreement` checks a known subject against
present and past verbs, short adjectives and participles. It skips
ambiguous cases such as `Его письма не было.` and doesn't infer a speaker's
gender from `я`. `RussianCaseForms` handles final phrases with known
prepositions and verbs. A small set of direct objects works even without
the pack. The installed word forms still take priority for those objects.
The keyboard never applies a grammar suggestion as you type.

`RussianGrammar` runs one request at a time. It checks for at least 40 MiB
of headroom before loading and 20 MiB before each inference. It opens a
memory-mapped CPU session per request and releases it after checking.
Repeated interrupted loads pause the tagger. A timeout, cancellation,
a document change or a failed guard discards the pending result.

`RussianMessage` supplies an initial capital and final period when needed,
only in the copy passed to the sentence checks. The same strict `RussianSentence`
parser and 240-character limit apply to that copy. The keyboard restores
the writer's style before previewing a suggestion. Apply and Undo still
compare against the original field.

`RussianTagger` tokenizes the sentence with WordPiece. The tagger
predicts edit labels for at most five passes. Only supported suffix and
verb-form edits can enter the preview. The policy checks the first word,
punctuation, number, tense, negation, protected words and matching lemmas.
It accepts at most two changed tokens. The thresholds are conservative.
See [decision 0004](../../docs/adr/0004-russian-quick-fix.md).

## Building the app

Use [the normal project generation steps](build-and-test.md). The first
generation runs `scripts/grammar-runtime.py` with Python 3.12+ via uv. It
downloads [Microsoft.ML.OnnxRuntime 1.30.0](https://www.nuget.org/packages/Microsoft.ML.OnnxRuntime/1.30.0)
from NuGet, checks SHA-512, extracts the iPhone and simulator slices,
checks the framework tree and copies the license and third-party notices
to the app. The cache lives in `ios/build/grammar-runtime/`. For a damaged
cache, move that directory aside and regenerate. No pack or speech weights
are required for an app build.

The Release app installs data and presents the practice field. That field
uses the keyboard extension for inference, just like a field in Notes. Both
keyboards compile the native tagger. The Debug app also compiles it for
hosted tests. The Release app excludes `RussianInference.cpp` and
`RussianTagger.swift` so it does not carry a duplicate copy of the runtime.

## Building a pack

Run from `ios/` with Python 3.12 and uv. This is a maintainer step.

```sh
uv run --no-python-downloads --locked --no-build --python 3.12 scripts/build-russian-grammar.py
(cd build/ru-grammar/release && shasum -a 256 -c SHA256SUMS)
```

The script pins [Proofbird GECToR](https://huggingface.co/proofbird/gector-bert-ru/tree/724f9637a83456bfcbf5c5b4064fe4c782c2aa06)
and the Russian swipe vocabulary by digest. It quantizes the embeddings
to four bits and the transformer to eight, writes the ORT model, builds
sorted token and word-form indexes, and packages the edit labels and
notices. The Python conversion tools use the adjacent script lock. The
mobile runtime is pinned separately and must load the result on iOS.

The v1 distribution contains `ZvuKey-Russian-v1.zip`, `NOTICE.txt` and
`SHA256SUMS`. The ZIP is 102,449,662 bytes. Its SHA-256 is
`3bcef150c0339d86e3b184f8bbcdf3d331150c70c2f168e7e4d65028e2dd5076`.
The converter can reorder ORT metadata. Verify predictions and all file
pins for each new release. Preserve the original assets for older builds.
Use a new tag, directory, archive and pins for a changed pack. Keep all
generated files and downloaded weights out of Git.

The [notice](https://github.com/gAmUssA/ZvuKey/releases/download/ru-grammar-v1/NOTICE.txt)
includes Proofbird's Apache 2.0 license and modification details. The
OpenCorpora-derived `verbs.dat` and `morphology.dat` remain under CC BY-SA
3.0. It also credits Leipzig (CC BY 4.0) and Tatoeba (CC0).

## Verification

Use the iPhone test command in [Build and test](build-and-test.md).
The default tests never download the pack. To include local pack tests,
pass the exact published ZIP to the simulator runner. The second switch
also exercises the app's real HTTPS download and should be used only when
the GitHub release is available.

```sh
export TEST_RUNNER_ZVUKEY_RUSSIAN_PACK="$PWD/build/ru-grammar/release/ZvuKey-Russian-v1.zip"
export TEST_RUNNER_ZVUKEY_TEST_RUSSIAN_DOWNLOAD=1
```

The recipe tests use synthetic data and cached Python packages once
installed. A sample isolated environment from `ios/` follows.

```sh
mkdir -p build/ru-grammar
uv export --locked --script scripts/build-russian-grammar.py --format requirements.txt --no-hashes -o build/ru-grammar/tools.txt
uv venv --no-python-downloads --python 3.12 build/ru-grammar/checks
uv pip install --python build/ru-grammar/checks/bin/python -r build/ru-grammar/tools.txt pytest==9.2.0
build/ru-grammar/checks/bin/python -m pytest -q scripts/tests/test_russian_grammar.py
```

In TestFlight, repeat the [phone checks](build-and-test.md#check-quick-fix-in-a-text-editor).
The simulator has no device keyboard memory limit. Verify stability on a
physical iPhone with the pack installed and with the pack removed.
