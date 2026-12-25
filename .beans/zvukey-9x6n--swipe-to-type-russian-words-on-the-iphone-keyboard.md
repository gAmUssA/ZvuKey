---
# zvukey-9x6n
title: Swipe to type Russian words on the iPhone keyboard
status: completed
type: feature
priority: normal
created_at: 2026-12-20T04:50:59Z
updated_at: 2026-12-25T16:49:50Z
parent: zvukey-vybv
blocked_by:
    - zvukey-py8c
---

Follow the existing English and Spanish swipe experience after phonetic typing is tested. Keep recognition on device, preserve privacy checks and verify Russian word paths, correction, editing, switching and performance with synthetic fixtures.

## Plan

- [x] Trace English and Spanish recognition, Russian language resources, and field restrictions
- [x] Connect Russian swipe recognition and the settings UI to the existing keyboard
- [x] Verify Russian word paths, casing, alternatives, editing, language changes and protected fields
- [x] Measure recognition quality and responsiveness with synthetic traces and document the results
- [x] Verify the iPhone build, checks and typing regressions

## Integration plan

The existing offline builder writes an HXTM v3 word and pair table for the keyboard bundle. Check its order, budget, character aliases and sample counts in Python and load it through TypingDecoderModel in XCTest. FullKeyboardSettings routes the shared swipe preference to the extension and the app preview through FullKeyboardView. Preserve the separate tap dictionary and all stored choices. Exercise both switch states and VoiceOver gating. Verify SwipeTyping and SwipeDecoder on actual keyboard coordinates with synthetic gestures, then check alternatives, retries, spacing, selection, split layouts and protected input through the key plane. Run the optimized performance suite, deterministic typing replays and full iPhone tests.

## Implementation notes

Russian gestures on ЙЦУКЕН, ЯШЕРТЫ, ЯВЕРТЫ and Транслит use one swipe-only HXTM table, mapped from the keyboard bundle. Conversational counts and an inflection-friendly news filter fit 170,000 Russian words and 98,656 pairs in 3,599,996 bytes. Preserving the ru-swipe filename keeps the ordinary dictionary, tap learning and dictation unchanged. The decoder checks Latin paths against the same Cyrillic word IDs. Repeated candidates collapse before the suggestion strip.

A separate development comparison replayed 4,120 synthetic gestures across vocabulary sizes, word-frequency weights and alternate spellings. Favoring the gesture and limiting secondary spellings to keys near the path improved first-choice accuracy from 3,808 to 3,851 correct. Tests caught missing spaces after a swipe followed by translit taps and stale alternatives after switching to English. Both cases now have passing regression tests.

## Verification in a separate app

On an isolated iPhone 17 simulator with iOS 27.0, enabled the installed keyboard in Settings and kept Full Access off. A local UIKit test editor received да from a swipe on ЙЦУКЕН and both phonetic layouts. Space-bar switches, privet and priwet to привет, ya to я, sh rollback and continuation, школа and жук all passed. The first handoff after dismissing the system picker produced a simulator extension-service exception. Reopening the editor loaded the same extension.

A test switched fields during a visible swipe preview. It caught surrounding-text reads by the retry queue and emoji strip after the switch. The engine now discards those readings and the strip skips its text lookups. Tests cover ten field changes each in three Russian modes with zero reads, text insertions or stale suggestions.

## Summary of Changes

Shipped Russian gesture decoding for the standard, two phonetic and transliteration layouts, including the existing preview trail, split geometry, retries, space handling and suggestion controls. The offline table is reproducible byte for byte. Its source credits, build instructions and phone checks accompany the extension.

The warnings-as-errors simulator suite passed 1,505 tests with 21 optional skips. The binary privacy audit and all five builder tests passed. Three optimized runs gave identical results for all 1,600 synthetic Russian gestures, with 1,567 first choices and 1,600 in the first three. The existing five-language swipe rankings matched the baseline. Ten cold extension launches and three Apple-to-ZvuKey switches passed in the test editor.

English and Spanish typing checks passed with the neural flag both ways, using the built-in fallback. Across five further replays with both deterministic hashing variables, all 32,071 outputs and scores matched the pre-keyboard commit f8007ba8. French and Polish passed. Three existing targets still fail on both revisions. German restores 0/52 unambiguous ß examples, Italian changes 1.03% of clean words and restores 84.93% of unambiguous accents, and Norwegian Bokmål changes 0.57% of clean words. Their critical cases all passed. No thresholds or language-specific rules were changed for those checks.
