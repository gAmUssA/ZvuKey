# Russian dictation review

Open **ZvuKey → Dictation → Russian dictation review** and turn on
**Review after dictation**. The switch starts off. Turn on **Developer
terms** separately to suggest English spellings for familiar technical
terms. Use **Russian** or **English** for the dictation language, or let
**Automatic** follow one of those keyboards.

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
| Открой гитхаб и запусти докер. | Открой GitHub и запусти Docker. | Developer terms |
| Если будет дождь мы останемся дома. | Если будет дождь, мы останемся дома. | RUPunct |

If the recognizer already got it right, there may be no offer. A missing
or misheard word usually needs a manual edit. For spelling and grammar,
use [Quick Fix](russian-grammar.md). Both work without a model download.

## Scope and privacy

- Review runs once on a completed local keyboard dictation. It does not run
  during typing, on live partials, on an app-only recording or on a
  manually pasted result. It skips Verbatim, Incognito, remote attempts,
  translations and failed translations.
- The input must have at least two Russian words and enough Cyrillic text
  to distinguish it from an English sentence with a Russian name. Review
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
- The keyboard uses the existing recording result plus four optional
  formatting flags. The review adds no history, clipboard entry, second
  transcript file or network request. Missing settings or flags mean
  no review. Switching it off does not remove a downloaded pack.

## Optional punctuation pack

Tap **Download · 30 MB** and choose Wi-Fi only or allow mobile data.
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

For 12 Russian references with case and punctuation stripped, the
Polished formatter alone reproduced 3 references exactly. The built-in
review reached 7 and the optional punctuation pass reached 10. With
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
| Previous built-in checks | 74 | 5 | 0 |
| Updated built-in checks | 138 | 4 | 0 |
| Previous checks with Proofbird | 155 | 9 | 0 |
| Updated checks with Proofbird | 205 | 6 | 0 |
| [SAGE 95M INT8](https://huggingface.co/krut42/voice-sage95m-int8/tree/d1081d00b11c11f57fa9853ce914f2d6d4086d50) | 143 | 53 | 135 |
| [SAGE for dictation](https://huggingface.co/davnozdubv/sage-ru-dictation-onnx/tree/918d6950a22b3678e646ae13c79b10b528587535) | 153 | 64 | 121 |

ZvuKey used the iOS simulator with the system generator disabled. The
SAGE baselines used greedy CPU ONNX decoding on the Mac without ZvuKey's
filters. At the 128-token limit, 14 unfinished generations were counted
as unchanged. Full pipelines and raw model outputs have different
constraints. Neither SAGE model ships in the app.

As a narrower comparison, 421 prompts had a capitalized Russian sentence,
lowercase following words, optional internal commas and one final mark.
On that subset ZvuKey with Proofbird matched 152 of 202 errors and
preserved all 219 clean sentences. Dictation SAGE matched 148 and
changed 8 clean sentences. SAGE 95M matched 137 and changed 4. A few
extra matches on examples used during development give little evidence
of a difference on new text. The clean changes are a reason to keep the
existing Proofbird pack and preview each edit.

For a chat replay, we took the 376 plain sentences ending in a period,
lowercased each one and removed the period. Before the change, the pack
path lost 63 suggestions. With the update, both paths matched their own
sentence results on all 376 pairs, including cases with no suggestion.
This measures consistency across writing styles. The table above measures
how often a suggestion matched a reference.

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
  -only-testing:HEXMobileTests/RussianDictationReviewTests \
  -only-testing:HEXMobileTests/RussianReviewKeyboardTests \
  -only-testing:HEXMobileTests/RussianPunctuationPackTests \
  -only-testing:HEXMobileTests/RussianLocalGrammarTests \
  -only-testing:HEXMobileTests/QuickFixTests \
  -only-testing:HEXMobileTests/DictationControllerTests/testRussianReviewIsCapturedOnceAndLeavesTheDeliveredTranscriptAlone
```

On an iPhone, use the examples above with remote dictation off. Try the
keyboard's own capture and an app mic session. Repeat in Airplane Mode
with and without the pack. Check the initial text, both undo actions,
the compact bar, split keys, both waveform positions and a cursor move
before Apply. Try Incognito and Verbatim. Switch speech models in the app
and verify the selected model and fallback after a cold start. Record
the iPhone model, iOS version, memory warnings and extension restarts.
Keep recordings and personal text out of test reports.
