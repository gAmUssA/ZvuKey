---
# zvukey-s8hs
title: Diagnose Cyrillic spellings of spoken English in ZvuKey
status: completed
type: bug
priority: high
created_at: 2026-12-23T00:16:14Z
updated_at: 2026-12-25T16:50:03Z
parent: zvukey-k593
---

Testers report English words appearing as Cyrillic during dictation. Check whether the recognition, language selection or text cleanup chooses that spelling. Use only synthetic data.

- [x] Trace local speech engines, shared cleanup and keyboard review for mixed and English speech.
- [x] Reproduce the spelling behavior with synthetic speech and control examples.
- [x] Document verified options, limitations and a safe next step.

Both GigaAM routes accept Russian and English without a decoding hint. Changing the selected language changes formatting. The normal local pipeline can use explicit Word replacements. Build 7’s opt-in developer review runs after insertion and checks a limited list of technical spellings. The Russian sentence gate requires two Cyrillic words and at least about half of the phrase in Cyrillic. Incognito, verbatim, protected, translated and remote text bypass review.

The owner clarified that the main case is an English sentence spoken with a Russian accent and requested an optional suggestion that can be accepted or dismissed.

- [x] Measure an English-specific alternative and choose a conservative on-device strategy.
- [x] Exercise the new behavior with failing tests before implementation.
- [x] Add the opt-in control and an English preview, preserving all existing text and privacy guards.
- [x] Verify app and keyboard integration, cancellation, Undo, compatibility, privacy and regressions.
- [x] Document the user-facing behavior and verify the reviewed change.

In three identical simulator runs per engine on 96 synthetic clips, English voice controls produced 12/12 English sentences on each engine. With a Russian voice reading the same English text, Multilingual v2 returned Cyrillic in 5/12 and Dev in 9/12, with two no-speech results on Dev. App Dev and in-keyboard Dev agreed. The existing review offered no English repair on these. The raw recognition already showed the spelling. These artificial examples do not measure real accents.

Boundary map before edits. RussianReviewPage is the only settings writer. DictationPipeline.Preferences.current snapshots the choice for the app DictationController and KeyboardLocalDictation, which produce review options on local results only. KeyboardResult and KeyboardSnapshot carry optional permission with no additional transcript. Older results continue to request only their original checks. KeyboardViewController passes the options to QuickFixSession, which rechecks consent and the target before QuickFixChecker and QuickFixPanel offer a preview. Verify with xcodebuild test -scheme HEXMobile -only-testing:HEXMobileTests/DictationControllerTests -only-testing:HEXMobileTests/RussianDictationReviewTests -only-testing:HEXMobileTests/EnglishDictationReviewTests -only-testing:HEXMobileTests/RussianReviewKeyboardTests -only-testing:HEXMobileTests/QuickFixTests and the full simulator suite. Verify the opt-in on a launched simulator.

Three Parakeet V2 runs gave the same raw readings. 10/12 Russian-voice English sentences matched the reference words, but the English model turned real Russian into unrelated English. The initial measurement harness failed to label empty V2 responses as no-speech. Fixed the accounting and checked the recorded outputs against both reruns. Apple SpeechTranscriber was unavailable and the simulator lacked the English DictationTranscriber asset. Use a local text check with explicit sound-alike spellings and English context. Avoid another decoder in the keyboard, any second shared transcript or automatic replacement.

Both baseline English typing replays passed with the two deterministic hashing flags, neural flag 0 and 1, 2,000 sentences, 4.05% noisy WER and both real-thumb gates. Optional jex-lm.bin absent. Before product changes xcodebuild test -only-testing:HEXMobileTests/EnglishDictationReviewTests produced 13 expected failed assertions in two of three tests, including the captured permission and all positive spelling examples. Negative controls passed.

A first text-only pass produced 5/5 and 4/9 exact English repairs of the Cyrillic outputs on the Russian voice, Multilingual and Dev respectively. Neither engine triggered an English proposal in 72 Russian or mixed-language controls. However, only three of the 81 Cyrillic outputs from two engines on a separate set of 84 English sentences received a suggestion. Many were truncated or merged, but some differed by a word the table lacked.

Extend the map. The existing read-only bundled English typing model is produced by the existing build and loaded via TypingDecoderModel.bundled. Its typing consumers and file format stay unchanged. QuickFixChecker will use this same local interface only for a single unresolved word in a sentence with English context. Check a unique spelling and an adjacent word pair. Verify with EnglishDictationReviewTests and both hash-seeded typing replays. Leave out unknown or ambiguous words when evidence is missing.

RussianSpelling.bundled will also read the existing ru-swipe dictionary in the unknown-word path. Reject Russian dictionary hits such as магазин even if the English dictionary could match magazine. Both dictionaries are read-only. Missing models must preserve the small built-in spelling check.

61 focused simulator tests passed after the implementation. Launched the app in English, Russian and Simplified Chinese. Verified the opt-in switch, localized example and default-off behavior with the real controls.

External editor checks on the disposable iPhone simulator showed two full-keyboard misses on cold entry. The original was in the editor, while Review and Undo were absent. Compact Apply, Undo and Dismiss passed, as did full Dismiss on a Cyrillic-only sample.

- [x] Trace and cover the missing cold-start Review offer in the full keyboard.

Handoff boundary. Both KeyboardLocalDictation and the app snapshot enter KeyboardViewController.insertDictation. Its existing QuickFixSession owns the expected insertion. UIKit text and selection callbacks refresh it. The full strip and compact bar consume the same validated action. An unchanged document, exact anchors, current permissions and nonprotected field remain mandatory. Verify with RussianReviewKeyboardTests, QuickFixTests and an isolated UIKit host running the installed extension via xcodebuild test.

The cold keyboard consumed the bridge result in viewWillAppear, before UIKit could reliably return the updated text. Waiting for viewDidAppear and refreshing Quick Fix immediately after insertion fixed both missing Review and missing manual Quick Fix. An isolated UIKit editor, a synthetic result producer and the installed keyboard passed ten consecutive cross-app checks on the disposable simulator. An eleventh check replayed the Dev text «Опен гит хаб энд чек зе лэйтест релиз.» with Developer terms enabled. Both layouts, explicit Apply, dismissal, Undo, surrounding text and opt-out passed. Removed the diagnostic traces and transient simulator fixtures.

The review guide documents the switches, constraints, manual checks and synthetic results. For 180 English sentences read by a Russian system voice, accepting every proposal increased exact matches from 59 to 71 on Multilingual v2 and 9 to 19 on Dev, ignoring case and punctuation. Most gains came on 36 short requests. No English proposals on 84 Russian or mixed prompts and 12 English voice controls per engine, or on the separate 641 Russian text controls. A Dev proposal preserved an incorrect Latin word. This cannot restore omitted words or estimate real-speaker accuracy.

Reproducibility boundary before test-only edits. A local standard-library Python tool will be the sole writer of synthetic English review WAVs and a prompt manifest under an ignored build directory, using the existing mixed prompts, typing samples with attribution and new synthetic prompts. A separate opt-in EnglishReviewReplayTests suite reads the manifest and both pinned GigaAM models, runs the regular dictation formatter with English and Russian selected, and reports only aggregate counts. No recording, install, external call or change to the previous comparison format. Check with pytest for prompt generation, direct file-only synthesis against the first experiment and xcodebuild test -only-testing:HEXMobileTests/EnglishReviewReplayTests. Keep tool dependencies outside the app.

- [x] Make the 288-clip comparison repeatable and verify both recognizers against the original experiment.

The replay will share the existing comparison-only recognizer loader with DictationComparisonTests, including the keyboard Dev path. The original 48-clip test will still require its own input and report. ZVUKEY_ENGLISH_REVIEW_CLIPS opts in to the new manifest and ZVUKEY_GIGAAM_FIXTURES supplies the two local model files. Run both test suites to check compatibility.

The initial full iPhone 17 simulator suite passed 1,658 tests with 20 conditional skips and zero failures. A focused run of 27 tests passed after refining the three localized release notes. Verified an unsigned Release build for arm64 with deployment target 18.0 and binary and source privacy audits. SwiftLint on touched files dropped from 39 on the base to 36 inherited findings on unchanged controller lines, with no new issues (zvukey-l4ip). The pre-existing main-thread audio setup test warning is tracked in zvukey-1gr2. Strict Swift compiler diagnostics passed.

Both hashing-seeded English typing gates passed with the neural switch set to 0 and 1. The first baseline differed on one name capital and one suggestion digest. A clean checkout of 8d17fcdc on the same simulator reproduced the lowercased name and digest without this patch. Both post-change gates matched this repeat and the second original baseline across all 6,002 text results, suggestion digests and scores. No user messages or live speech were used.

The file-only generator reproduced all 288 original PCM sample sequences. Three runs of the new benchmark matched on every aggregate score for both app decoders and keyboard Dev. Each run passed all 16 selected tests. Six pytest cases and Ruff and Pyright passed. Additional local typing checks passed 14 tests including three strata with 650 cases. The optional sequential prediction benchmark needs a separate model, which is absent.

Updated the local dictation and setup guides, decision 0006 and the in-app release notes for the next build. Checked all 154 local Markdown links and the nine changed localization keys in English, Russian and Simplified Chinese. This source change includes no signed distribution or change to a speech model.

## Summary of Changes

Added English spelling as a separate opt-in after local dictation. Preserve the inserted text until the speaker taps Apply, support dismissal and Undo, and decline uncertain readings. Fixed the lost Review offer when the keyboard is first shown in an editor. Added repeatable file-only speech comparisons and synthetic keyboard tests. The examples cover common sound-alikes and one unfamiliar word with dictionary support. A physical iPhone check with accented English remains necessary to measure the benefit for real speakers.
