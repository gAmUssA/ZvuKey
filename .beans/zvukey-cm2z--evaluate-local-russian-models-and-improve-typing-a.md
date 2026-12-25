---
# zvukey-cm2z
title: Evaluate local Russian models and improve typing and voice
status: completed
type: feature
priority: normal
created_at: 2026-12-22T03:17:28Z
updated_at: 2026-12-25T16:50:00Z
parent: zvukey-skif
---

Follow up on zvukey-g6mp for the next build. Keep every feature optional, offline and reversible. Do not change signing or distribute a new binary.

- [x] Establish deterministic baselines and map text, audio, stores and re-entry points.
- [x] Evaluate Russian dictation cleanup for punctuation, case and developer terms with filters that preserve content.
- [x] Extend Russian Quick Fix using measured rules and compare with SAGE, including clean controls.
- [x] Compare multilingual Parakeet with GigaAM Dev on synthetic Russian, English and mixed dictation, including footprint and failure paths.
- [x] Integrate verified offline options with settings, language, field and memory guards, preserving the existing fallback.
- [x] Verify user flows, privacy, typing, documentation and build checks.

## Boundary map

- App settings and downloads write App Group preferences and verified punctuation files. The keyboard reads them with missing or disabled settings using the earlier behavior. Verify storage and installation in the Russian dictation tests.
- DictationController and KeyboardLocalDictation produce completed dictations. KeyboardResult and KeyboardSnapshot deliver to KeyboardViewController. Keep old snapshots readable and do not duplicate the text. Test handoff, expiry, cancellation and protected fields.
- The keyboard's QuickFixSession and QuickFixEdit own review, Apply and Undo. QuickFixChecker and BasicGrammar check only requested spans. Verify these with QuickFix, RussianPack and dictation integration tests.
- Parakeet Ultra and GigaAM Dev already have app and keyboard routes. Keep existing stores and memory checks. Use synthetic speech. Run xcodebuild test -project HEXMobile.xcodeproj -scheme HEXMobile on the isolated iPhone simulator.

On 7a9fa906 both 2,000-sentence English replays passed with 4.05% noisy WER and 0.10% clean changes. The private LM is absent.

Four isolated iOS 27 Simulator runs, each using 36 offline synthetic clips. Mixed word errors were 9/57 for keyboard and host Dev, 10/57 for GigaAM v2 and 13/57 for Ultra. Peak process footprint above baseline measured 15.34/21.22/31.31/60.14 MiB. Keep standard models and existing fallback. Exposed the Parakeet route in Settings and verified both languages with missing models and constrained keyboard limits. The selected local tests passed 32 with the network-only test skipped.

The opt-in checker gained bounded Russian inflections, count agreement, prepositions, hyphens and clause boundaries. Exact proposals on the same 257 synthetic errors rose from 74 to 127 with built-in checks and from 155 to 199 with Proofbird. Both pipelines preserved all 384 controls. Unfiltered greedy SAGE-95 and SAGE dictation proposed 143 and 153 exact fixes and changed 135 and 100 controls. The 27 English, ambiguous or skip probes were run but excluded from these Russian scores. The examples informed development and are regression checks, not estimates of field accuracy.

Using synthetic transcripts, optional cleanup matched 10/12 short unpunctuated Russian references with the pinned RUPunct export, up from 7/12 with rules alone and 3/12 with just the original punctuation. All 199 controls were preserved. On mixed speech the developer terms recovered two more reference terms for GigaAM Dev and three for Ultra. The small tagger adds about 12 MiB at peak in this simulator study with mapped embeddings. Propose changes only after insertion and require Apply.

The default remains off. The app and keyboard carry optional permissions for local Russian or English results. The keyboard checks the inserted text on device and offers Review beside Undo dictation, with full field validation and one-tap restore. Verified delayed host delivery, both waveform positions, real model installation, removal, damaged files, memory fallback, and English, Russian and Simplified Chinese UI. Both fixture sets reproduced byte for byte. For whole phrase switches across 24 clips, v2 had 5 word edits, Dev 29 and Ultra 52 over 176 reference words. The keyboard Dev decoder increased peak simulator process footprint by 14 MiB, Ultra by about 62 MiB.

After adding polite requests and guarding ambiguous clauses, exact grammar matches reached 129/257 without a pack and 201/257 with it, still no changes to 384 controls. A repeat at the dictation SAGE card's 128-token limit gave 153/257 and changed 121 controls. Within the 202 plain sentence errors both upgraded ZvuKey and dictation SAGE matched 148. Only SAGE changed any of their 219 clean controls (8). Keep the existing grammar pack and use RUPunct for optional punctuation.

Verification on the expanded corpus now gives 135/257 exact matches with basic checks, 205 with Proofbird and 0 changes to 384 controls. For 202 complete sentence errors the scores are 82 and 152. Guarded the distinction between «Кто то письмо написал?» and «Кто-то звонил?» and stopped crossing out a whole word when only a comma was added. Added [a reproducible replay](../ios/docs/russian-dictation-review.md#verification) and [decision 0005](../docs/adr/0005-russian-dictation-review.md).

The expanded simulator suite passed 1,631 with 22 optional skips before the last UI refinements. The Russian keyboard and preview checks passed 40/40 after them. English and Chinese targeted checks passed too. Both English gates held at 4.05% noisy word error and 0.10% clean changes, with no private model. Unsigned Release for arm64 passed the binary privacy and product-name checks. The research simulator build passed. Local script tests passed 29, recipe tests 10, relay tests 44 and synthetic streaming scenarios 4. SwiftLint found no new diagnostic locations against the original 48-file set. The repository-wide adoption and the simulator audio warning remain in zvukey-l4ip and zvukey-1gr2.

## Summary of Changes

Added optional local dictation review and a separate developer vocabulary switch. Review has a preview, explicit Apply and a short Undo window. The optional RUPunct download uses verified files and a mapped embedding. Expanded manual Russian grammar and spelling checks and localized the settings. Kept Proofbird for optional grammar, compared two SAGE exports and added repeatable speech and text comparisons. Recommend GigaAM Multilingual v2 for longer language switches and Dev for its lower memory use. No change to the default speech engine.

Measurements used synthetic fixtures on a simulator and local CPU. A physical iPhone is still needed for keyboard memory pressure and natural speech. No signing for distribution, TestFlight upload or website publication.
