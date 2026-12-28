---
# zvukey-fdkq
title: Check inconsistent Russian correction on a repeated simulator run
status: completed
type: bug
priority: high
created_at: 2026-12-27T01:56:59Z
updated_at: 2026-12-28T07:28:21Z
parent: zvukey-bl0x
---

During the build 15 public suite, AutocorrectEngineTests.testRussianCorrectsInRussianNeverEnglish corrected спасибл to спасиб instead of спасибо on a second run on the same simulator. The first full run passed.

- [x] Compare the unmodified main snapshot and release code on reused and fresh simulator state.
- [x] Identify any behavior change or nondeterministic test input and keep the Russian regression assertion intact.
- [x] Verify the full clean release configuration and document any follow-up.

## Reproduction so far

The initial full suite passed, then one repeat failed at the final Russian word. The full suite on a clean iPhone 17e simulator passed, including the original assertion. The same test also passed five times in isolation on the affected simulator. An archive of main at 13c67f93 passed four isolated runs and three runs of the full 105-test AutocorrectEngineTests suite.

The test exercises the live system dictionary through SystemTextChecker. Neither the assertion nor the spelling engine changed in this branch. The intermittent output has not been isolated to a specific input yet.

The unchanged assertion passed again on the original simulator in a full build 15 rerun. It also passed with the optional Compact Ultra configuration. Preserve the alternate output as a regression case for build 16. Compare the system's candidate lists and ordering on the same synthetic word when investigating. Do not log real typing.

The unchanged assertion passed again at the build 15 release commit in both the public and Compact Ultra runs. Build 16 carries the repeatability investigation alongside zvukey-2byw.

Build 16 passed the original assertion on fresh iPhone 17e simulators with the public and Compact Ultra projects. The 641-example Russian comparison also passed on the clean release commit. It checks a separate set of inputs. The repeated-session dictionary difference still needs a reproducible case.

## Summary of Changes

The live simulator ranked спасибо first and спасиб second for спасибл and accepted both as words. A controlled reversal reproduced the exact shortened result in the strip and on Space. The old score gave deletion 0.70 and the second-ranked neighboring key 0.73. The earlier phone's actual order is unknown.

Prefer six frequent dictionary-validated words after one adjacent final-key slip, using the displayed Russian layout. Keep valid words, blocked and learned terms, literal fields and the existing language rules intact. The original live test and 134 additional tests passed, including missing, reversed and late candidates, both phonetic layouts and disabled autocorrection.
