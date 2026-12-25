---
# zvukey-bimw
title: Check everyday Russian messages in the keyboard without a final period
status: completed
type: bug
priority: high
created_at: 2026-12-22T05:21:01Z
updated_at: 2026-12-25T16:50:00Z
parent: zvukey-skif
---

Follow up on zvukey-shei and zvukey-cm2z. A short Russian message without final punctuation got no suggestion in the keyboard. Preserve preview, Apply and Undo. Use only synthetic fixtures.

- [x] Reproduce the miss through the keyboard and trace the basic and pack paths.
- [x] Handle unpunctuated and lowercase messages and safe agreement and place forms. Keep explicit punctuation, case and boundaries intact.
- [x] Verify keyboard edits, protection, pack and fallback on the simulator. Document the limits.
- [x] Check the full suite, model replay, English typing, privacy, builds and diagnostics.

## Scope

QuickFixEdit captures the host selection or current sentence. QuickFixSession submits that text, previews the result and revalidates before Apply and Undo. QuickFixChecker runs the local rules before RussianGrammar, which accepts a strict single sentence for the word forms, spelling and Proofbird checks. Keep the model and stored files unchanged. Exercise both paths through xcodebuild test with RussianReviewKeyboardTests, QuickFixTests, RussianPackTests and RussianComparisonTests, then try a separate message editor. Check the explanatory text in the keyboard and the practice page against the same examples.

On 1e90edec the full keyboard's check button captured the intended sentence but returned nil. The real pack returned the sentence-format hint before trying the tagger. In a paired replay, 63 of 376 lowercase drafts without periods lost the correction their sentence versions received. The basic path had the same output across the pairs but missed both errors in the short playground example. The grammar install, corruption and memory checks passed separately.

Added a chat adapter in front of the same strict RussianSentence parser. It removes only the case and punctuation it inferred. Extended the built-in rules for plural verbs and a short list of unambiguous activity and place combinations. The extension now proposes both edits in a separate iPhone simulator text view without the pack. Verified Apply, Undo, selection, lowercase, English and no change for motion or games.

Installed the real grammar download from Settings on iOS 27. Verified the extension in the app's practice field, in an independent editor and in recipient-free Messages drafts. The pack corrected a lowercase agreement error in all three. The built-in fix worked in Messages before and after removing the pack. All test drafts were synthetic and discarded. Confirmed Russian Settings copy, separate missing-pack and unsupported-format hints, and updated the examples and device steps.

## Summary of Changes

Russian Quick Fix checks lowercase and unpunctuated drafts using the current pack. The keyboard preserves the writer's style, offers local agreement and location fixes and explains limited checks in English, Russian and Simplified Chinese. A real Release extension passed both examples in unsent Messages drafts. A Messages animation delayed one automation run past the Undo window. The unchanged full flow passed in 12 seconds after relaunching Messages.

Verified 59 focused tests, the full simulator suite (1,641 passed, 20 optional skips), 376 paired chat replays on each path, 384 controls untouched, real pack installation, 83 tooling and relay tests, both deterministic typing settings, SwiftLint, privacy, naming and Release builds. The optional private English model was absent. The simulator audio warning is tracked in zvukey-1gr2. Device memory and Telegram on a physical iPhone remain manual checks.
