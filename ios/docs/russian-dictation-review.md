# Dictation review

Open **ZvuKey → Dictation → Dictation review** and turn on **Review after
dictation** for Russian punctuation and capitalization. **English spelling**
and **Developer terms** are separate options. All three switches start off.
Use **Russian** or **English** for the dictation language, or let **Automatic**
follow one of those keyboards.

1. [Set up local dictation](dictation.md#russian-and-english-on-device)
   and speak from the ZvuKey keyboard. Finish the recording.
2. The normal transcript appears in the field. If ZvuKey has a suggestion,
   tap **Review** (the blue checkmark) within 20 seconds. Continuing to
   type dismisses it. **Undo dictation** removes the inserted words.
3. Compare the suggestion with **Dictated text**. Tap **×** to keep your
   original words or **Apply** to accept the suggestion.
4. **Undo** restores the original dictation for up to 20 seconds while
   the text, field and cursor still match.

| If the transcript reads | Possible suggestion | Requires |
| --- | --- | --- |
| Я думаю что успею. | Я думаю, что успею. | Built-in checks |
| Привет как дела | Привет, как дела? | Built-in checks |
| Спасибо всё работает | Спасибо, всё работает | Built-in checks |
| Можно ли перенести звонок | Можно ли перенести звонок? | Built-in checks |
| Я хотел узнать можно ли перенести звонок | Я хотел узнать, можно ли перенести звонок | Built-in checks |
| I need this by фрайдей. | I need this by Friday. | English spelling |
| Ай нид зис бай фрайдей. | I need this by Friday. | English spelling |
| Открой гитхаб и запусти докер. | Открой GitHub и запусти Docker. | Developer terms |
| Если будет дождь мы останемся дома. | Если будет дождь, мы останемся дома. | RUPunct |

If the recognizer already got it right, there may be no offer. A missing
or misheard word usually needs a manual edit. For spelling and grammar,
use [Quick Fix](russian-grammar.md). Both work without a model download.

## English spelling

If you spoke an English sentence and the recognizer wrote some or all
of it in Cyrillic, **English spelling** can offer one reading of the
sentence. Try the example on the settings page to see the result before
you dictate. There is no audio replay, translation or second speech model.

The check looks for at least two different English clues in one short
sentence of 3–40 words. It preserves Latin words and punctuation. It
matches familiar pronunciations first. For one remaining lowercase
Cyrillic word it can consult the bundled typing dictionaries. That word
must be absent from the Russian dictionary and have a single likely
English spelling supported by a neighboring word. Names and loanwords
alone are insufficient. Technical spellings like GitHub also require
**Developer terms**. It recognizes both `гитхаб` and `гит хаб` in this
mode. Existing all-Latin spellings stay as dictated.

Build 10 can also recognize one lowercase word with a Cyrillic stem
and the Latin ending `ment` or `ing`. For example, **Review** can show
“Please check the deployment.” for “Please check the деплойment.”
The suggested spelling must keep the ending. After verbs such as
“check” or “open”, a joined article such as `зелоги` can become
“the logs”. “Send me the линг” can become “Send me the link”.
The same word in “Send this to Линг” stays a name. The checker
allows only one of these repairs or one dictionary lookup per sentence.

An uncertain match, several unknown words or a missing word can leave
the text unchanged. Check the whole proposal before applying it. This
feature cannot recover missing audio or fix an English word already
written with the wrong Latin letters. Switching the option off also
withdraws permission to apply a pending English proposal.

## Scope and privacy

- Review runs once on a completed local keyboard dictation. It does not run
  during typing, on live partials, on an app-only recording or on a
  manually pasted result. It skips Verbatim, Incognito, remote attempts,
  translations and failed translations.
- When there is no English proposal, the Russian checks still require
  at least two Russian words and enough Cyrillic text to distinguish a
  Russian sentence from an English sentence with a Russian name. Review
  accepts at most 240 characters and 40 words. Use simple words
  and punctuation. Numbers, links, identifiers, mixed alphabets within
  a word, multiline text and more complex punctuation skip this pass.
- Protected fields and missing document identifiers disable review.
  A changed field, truncated context or moved cursor can suppress it.
  The keyboard checks the document, exact text, selection and surrounding
  characters before showing, applying or undoing the suggestion. It never
  moves the cursor to collect more context.
- Custom vocabulary, learned corrections and replacement spellings take
  precedence. A matching phrase skips review. **Lowercase** suppresses
  capitals and developer terms. **Casual** keeps lowercase starts.
  **End with a period** controls the generated period in Polished style.
  Only an automatic period can turn into a question mark.
- The keyboard uses the existing recording result and its formatting
  permissions. Review adds no history, clipboard entry, second transcript
  file or network request. Older results without English permission can
  still use the existing Russian checks. Switching review off leaves
  downloaded packs in place.

## Optional punctuation pack

Tap **Download 30 MB** here or in **Dictation → Models and downloads → Russian punctuation**.
Choose Wi-Fi only or allow mobile data.
Leave 80 MB free while installing. The app downloads two pinned files
directly from Hugging Face. It installs about 31 MB in the shared App Group,
excluded from backup. **Remove** deletes the pack, leaving the built-in
rules, developer terms and separate grammar pack available.

| File | Source |
| --- | --- |
| `vocab.txt` | [RUPunct Small](https://huggingface.co/RUPunct/RUPunct_small/tree/97aa9196b313e931424a5401fa42bc69dd15acd9) |
| `rupunct_small_int8.onnx` | [INT8 export by ekhodzitsky](https://huggingface.co/ekhodzitsky/rupunct-small-onnx/tree/c4a35be7e4a413cdfb08427db75b621b571569c9) |

Both cards list MIT. See [Acknowledgements](acknowledgements.md).
[The installer](../HEXMobile/RussianPunctuationInstaller.swift) checks
byte counts and SHA-256 before conversion. It sorts the vocabulary into
a WordPiece lookup table and moves the large embedding into an external
ONNX data file. The offsets apply only to this exact export. The keyboard
can map the embedding read-only. A CPU comparison with the original
export produced identical logits at 4, 9, 32, 64 and 128 tokens.

[The pack contract](../HEXShared/QuickFix/RussianPunctuationPack.swift)
pins all three installed files. The app checks them in staging before
publishing a generation with a new receipt in `ru-punctuation-v1`.
The keyboard verifies files again before use. A new export requires
a new version, conversion recipe, pins and comparison. Preserve the
older files for installed clients.

The keyboard serializes punctuation and Proofbird checks. It requires
28 MiB of headroom before loading RUPunct and 16 MiB before inference.
A missing file, failed check, interrupted load or low memory leaves
the built-in pass available. Cancellation and the eight-second deadline
discard a request. The extension releases the session after each check.

The model sees lowercased words only when there is no interior punctuation
after built-in checks. It cannot generate text. For each word's first
subtoken, sum probabilities across the three capitalization variants
of each mark. Accept only commas between words or a question mark at the
end with probability at least 0.8. The other marks and casing predictions
are ignored. See [decision 0005](../../docs/adr/0005-russian-dictation-review.md).

## What we measured

These are synthetic regression checks. Some examples informed the
rules. The counts describe this set and cannot predict accuracy for a
particular speaker, device or app.

### English spelling

We ran 288 synthetic clips per GigaAM model on an iPhone simulator.
For the English test, the macOS Milena voice read 180 English prompts
at 155, 170 or 185 words per minute. These included 36 short requests
and examples and 144 English sentences from the
[typing benchmark](../benchmark/typing/README.md). Each decoder gave the
same transcripts on three baseline passes. For build 10 we replayed the
same clips before and after changing the spelling rules. Some examples
informed the rules, so this measures regression coverage.

The table counts whole sentences with the expected words, ignoring
case and punctuation. **With review** assumes the tester tapped
**Apply** on every English offer. We enabled **Review after dictation**,
**English spelling** and **Developer terms**. Empty results count as misses.

| Speech model and sample | Sentences | Original | Offers | With review |
| --- | ---: | ---: | ---: | ---: |
| Multilingual v2, short requests and examples | 36 | 20 | 10 | 30 |
| Multilingual v2, varied sentences | 144 | 39 | 3 | 42 |
| Dev, short requests and examples | 36 | 4 | 9 | 13 |
| Dev, varied sentences | 144 | 5 | 2 | 6 |

The new rules recovered one more of the 36 requests with Multilingual
(29 to 30). Neither model lost a correct sentence. Multilingual returned
no text on 19 of the 180 prompts and Dev on 55.
One Dev offer corrected the Cyrillic words but left a misheard Latin
word in place. The English and Russian formatting languages produced the
same offers. In the 288-clip replay, the keyboard Dev decoder matched
the app’s Dev counts in every group. These synthetic voices cannot
stand in for real speakers with an accent.

The remaining clips included 84 Russian or mixed-language examples
and 12 English controls spoken by Samantha. Neither model triggered an
English offer on those 96 controls. A separate stress test used 12
phonetic respellings read by Milena. With review, exact matches went from
1 to 6 with Multilingual and 2 to 4 with Dev. Build 9 reached 5 and 3
respectively. No English offer appeared on the
641 [Russian text fixtures](../benchmark/dictation/russian.json).
See [decision 0006](../../docs/adr/0006-english-dictation-spelling.md).

### Russian punctuation and developer terms

For 12 Russian references with case and punctuation stripped, the
Polished formatter alone reproduced 3 references exactly. Build 10 reached
7 with built-in review and 10 with the optional punctuation pack. The
expanded rules reached 11 and 12 respectively. These examples helped
develop the rules, so the scores measure regression coverage. With
developer terms enabled, the number of Latin terms retained out of 13
in [technical dictations](../benchmark/dictation/README.md) rose from
6 to 8 for Dev, 5 to 7 for Multilingual v2 and 2 to 5 for Ultra.
English transcripts and 199 already clean controls stayed unchanged.
The simulator host's peak footprint went from about 20 to 32 MiB on
the isolated 344-input review run. A physical keyboard may have much
less free memory.

## Grammar comparison

The [641 Russian prompts](../benchmark/dictation/russian.json) cover
257 errors and 384 controls, including single words and short messages.
We excluded 27 English, ambiguous or skip probes before scoring.
An exact match must reproduce one of the accepted references.
Other proposed edits include incomplete fixes. A clean change counts even
if only casing or punctuation changed.

| Path | Exact fixes | Other edits on errors | Changes to controls |
| --- | ---: | ---: | ---: |
| Build 10 built-in checks | 138 | 4 | 0 |
| Expanded built-in checks | 163 | 3 | 0 |
| Build 17 built-in checks | 218 | 2 | 0 |
| Build 10 with Proofbird | 205 | 6 | 0 |
| Expanded checks with Proofbird | 213 | 5 | 0 |
| Build 17 with Proofbird | 239 | 3 | 0 |
| [SAGE 95M INT8](https://huggingface.co/krut42/voice-sage95m-int8/tree/d1081d00b11c11f57fa9853ce914f2d6d4086d50) | 143 | 53 | 135 |
| [SAGE for dictation](https://huggingface.co/davnozdubv/sage-ru-dictation-onnx/tree/918d6950a22b3678e646ae13c79b10b528587535) | 153 | 64 | 121 |

ZvuKey used the iOS simulator with the system generator disabled. The
SAGE baselines used greedy CPU ONNX decoding on the Mac without ZvuKey's
filters. At the 128-token limit, 14 unfinished generations were counted
as unchanged. Full pipelines and raw model outputs have different
constraints. Neither SAGE model ships in the app.

As a narrower comparison, 421 prompts had a capitalized Russian sentence,
lowercase following words, optional internal commas and one final mark.
On that subset built-in checks went from 85 to 110 and then 165 matches
out of 202 errors. With Proofbird the count rose from 152 to 160 and then
186. Both paths
preserved all 219 clean sentences. Dictation SAGE matched 148 and
changed 8 clean sentences. SAGE 95M matched 137 and changed 4. A few
extra matches on examples used during development give little evidence
of a difference on new text. The clean changes are a reason to keep the
existing Proofbird pack and preview each edit.

For a chat replay, we took the 376 plain sentences ending in a period,
lowercased each one and removed the period. Build 10, the expanded checks
and build 17 matched their own sentence results on all 376 pairs, with
and without the pack, including cases with no suggestion.
This measures consistency across writing styles. The table above measures
how often a suggestion matched a reference.

## Replay English speech

For build 15, the keyboard Dev decoder returned no words for 7 of 36 short
requests and 48 of 144 varied English examples read by Milena. The activity
check identified all 55 as audible. The app's Dev decoder produced the same
counts. None of the 84 Russian or 12 English controls returned an empty result.
These synthetic cases exercise the [retry prompt](dictation.md#when-dev-hears-sound-but-returns-no-words).
They don't measure recognition accuracy with real speakers or how often
background noise will trigger an offer.

From `ios/`, prepare the [two local GigaAM files](build-and-test.md#check-gigaam-with-synthetic-speech)
and set `SIM_UDID` to a disposable simulator. The Mac needs the Milena
and Samantha voices. The following command synthesizes WAV files without
playing audio. It replaces only the generated review clips and manifest
in the chosen directory. Use a dedicated folder under `build/`.

```sh
set -eu
clips="$PWD/build/english-review"
uv run --no-project --no-python-downloads --python 3.12 \
  benchmark/dictation/english_review.py "$clips"
TEST_RUNNER_ZVUKEY_ENGLISH_REVIEW_CLIPS="$clips" \
TEST_RUNNER_ZVUKEY_GIGAAM_FIXTURES="$PWD/build/gigaam-fixtures" \
  xcodebuild test -project HEXMobile.xcodeproj -scheme HEXMobile \
    -destination "id=$SIM_UDID" -parallel-testing-enabled NO \
    -only-testing:HEXMobileTests/EnglishReviewReplayTests
```

The [prompt list](../benchmark/dictation/english-review.txt) supplies
short requests, pronunciation pairs and controls. The generator also
reads the [bilingual examples](../benchmark/dictation/README.md) and the
first 144 distinct four-to-nine-word English samples made up of letters,
apostrophes and spaces in the [typing corpus](../benchmark/typing/README.md).
The manifest keeps the Tatoeba IDs and authors.

The simulator runs both app decoders and the keyboard Dev decoder.
For each group it prints the clip count, empty results, original matches,
offers, matches after accepting every offer and lost matches. It compares
offers across the two formatting languages. No transcript is written to
disk by the test. Missing models, clips or unexpected decoder errors fail
the run. To check the prompt selection without audio, run
`uv run --no-project --python 3.12 --with pytest==9.2.0 python -m pytest tests/test_english_review.py`
from `ios/benchmark/dictation/`.

## Verification

From `ios/`, with a generated project and `SIM_UDID` set, run the checks
below. To include the real model tests, set
`TEST_RUNNER_ZVUKEY_PUNCTUATION_FIXTURES` to the absolute path of an
ignored folder containing the two original files from the pinned sources.
To exercise the Wi-Fi download, also set
`TEST_RUNNER_ZVUKEY_TEST_PUNCTUATION_DOWNLOAD=1`. Both are optional.
The [grammar pack tests](russian-grammar.md#verification) use separate
variables.

The opt-in replay uses the same synthetic examples with the system
generator disabled. Without local fixtures it checks the built-in rules.
Each supplied pack adds a second pass using an isolated installation.
In the test log, look for `Quick Fix basic` and `Dictation basic`.
The test counts exact fixes, other proposals and changes to clean text.
It fails if a score regresses. On a different simulator, check availability
of iOS spelling suggestions when investigating a word count change.

```sh
TEST_RUNNER_ZVUKEY_COMPARE_RUSSIAN="$PWD/benchmark/dictation" \
  xcodebuild test -project HEXMobile.xcodeproj -scheme HEXMobile \
  -destination "id=$SIM_UDID" -parallel-testing-enabled NO \
  -only-testing:HEXMobileTests/RussianComparisonTests
```

For narrower checks of the keyboard, installation and formatting paths,
run the following tests.

```sh
xcodebuild test -project HEXMobile.xcodeproj -scheme HEXMobile \
  -destination "id=$SIM_UDID" -parallel-testing-enabled NO \
  -only-testing:HEXMobileTests/EnglishDictationReviewTests \
  -only-testing:HEXMobileTests/RussianDictationReviewTests \
  -only-testing:HEXMobileTests/RussianReviewKeyboardTests \
  -only-testing:HEXMobileTests/RussianPunctuationPackTests \
  -only-testing:HEXMobileTests/RussianLocalGrammarTests \
  -only-testing:HEXMobileTests/QuickFixTests \
  -only-testing:HEXMobileTests/DictationControllerTests/testRussianReviewIsCapturedOnceAndLeavesTheDeliveredTranscriptAlone
```

On an iPhone, use the examples above with remote dictation off. With
**English spelling** enabled, say “I need this by Friday” in your normal
voice. Compare both GigaAM models. If the result already reads correctly
in English, expect no English offer. If it matches a Cyrillic example,
try dismissing the preview, then repeat and try **Apply** and **Undo**.
Check a genuine Russian sentence with the same settings. Repeat with
**English spelling** off and verify Russian review still works.

Try the keyboard's own capture and an app mic session. Return to a text
editor with a completed result while the keyboard is opening. Check that
the result appears once, that **Review** appears for a supported phrase
and that the previous message stays intact. Repeat in Airplane Mode
with and without the pack. Check the initial text, both undo actions,
the compact bar, split keys, both waveform positions and a cursor move
before Apply. Try Incognito and Verbatim. Switch speech models in the app
and verify the selected model and fallback after a cold start. Record
the iPhone model, iOS version, memory warnings and extension restarts.
Keep recordings and personal text out of test reports.
