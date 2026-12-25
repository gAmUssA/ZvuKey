---
# zvukey-shei
title: Add offline Russian spelling and grammar to Quick Fix
status: completed
type: feature
priority: high
created_at: 2026-12-21T22:56:40Z
updated_at: 2026-12-25T16:49:58Z
parent: zvukey-nfny
---

Implement the build 6 Russian Quick Fix from investigation zvukey-dg2b. Keep checks on demand, preserve existing privacy boundaries and review each change.

- [x] Add local Russian word choices, review and undo without a model download.
- [x] Build a verified Russian grammar pack with license notices, reproducible inputs and native runtime support.
- [x] Support optional installation, safe sentence corrections, cancellation, limits and fallback in the app and keyboard.
- [x] Test realistic Russian examples, model behavior, privacy, keyboard safeguards and memory. Document usage and decisions.
- [x] Verify the complete release candidate and prepare build 6 for phone testing.

Quick Fix spelling passed 25 focused tests on iPhone 17 simulator with no pack. This includes 11 misspellings and 13 preservation examples, alternative selection, stale field rejection and undo. Both baseline English replays passed with the optional LM flag set to 1 and 0. No private weights present.

The pinned build tool produced a 102,443,442-byte ZIP. Its mixed ORT model matches the reference logits on 379 inputs. The real pack passed focused iPhone simulator tests for install, replacement, grammar, spelling and low memory. One safety test exposed a plural/genitive ambiguity. After tightening the number guard, the focused suite passed 47 tests. The user approved a GitHub asset release and both existing TestFlight groups.

The pinned distribution pack is now 102,449,662 bytes. Rebuilding the recipe matched all five data and notice files and all 379 sets of model scores. ORT serialization reordered header bytes, so the app verifies the published archive and each of its six entries. Russian and English iPhone 17 simulator runs preserved all 347 keep cases and ranked all 44 spelling answers first. Exact corrections with the pack were 144/224 versus 69/224 with the basic path and Apple generation disabled. Nine suggestions corrected only part of the problem. No tester text or audio was used.

Added practice examples, the release entry, translations, keyboard and build instructions, third-party notices and decision 0004. Checked the real pack, replacement, removal, corruption, simulated low memory, stale selection and undo. Fresh project generation matched the cached runtime. Both GigaAM decoders passed with synthetic speech. The release keyboard keeps the tagger and the host excludes a duplicate, saving 36,791,808 bytes in the unsigned device build. The existing synchronous audio-session warning remains tracked in zvukey-1gr2.

Both post-change 2,000-sentence English replays and real-thumb tests passed. Noisy WER stayed 4.05%, correct-word changes 0.10% and both critical checks passed. The switches produced identical output after the change. One case-only proper-name variation was already present across the two baseline runs. No private neural weights were installed.

## Summary of Changes

ZvuKey 1.0.0 (6) offers Russian word choices and basic checks offline. The app can install or remove a verified Proofbird and OpenCorpora pack. Only explicit checks use the keyboard's CPU tagger. Review, protected-field checks, Apply and Undo remain in control. The app includes practice examples and release notes. The pack, licenses, source pins, runtime integration and fallback behavior are documented in ios/docs/russian-grammar.md and decision 0004.

Verified the public and research targets, privacy gates, typing replays, spelling choices, grammar and synthetic speech paths. A physical phone is still needed to evaluate real keyboard extension memory. The GitHub release and TestFlight delivery are tracked separately from these source changes.
