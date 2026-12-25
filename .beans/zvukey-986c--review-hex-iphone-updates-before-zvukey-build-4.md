---
# zvukey-986c
title: Review Hex iPhone updates before ZvuKey build 4
status: completed
type: task
priority: normal
created_at: 2026-12-20T19:17:22Z
updated_at: 2026-12-25T16:49:52Z
parent: zvukey-q5ly
---

Review the Hex dev range from the documented iPhone checkpoint. Import compatible fixes only. Preserve Russian typing, placement preferences, private fields, local speech and the personal build configuration.

- [x] Check the Hex history and all relocated iPhone inputs.
- [x] Import or document the decisions for the reviewed range.
- [x] Verify the selected changes, privacy, typing and release integration.

## Review

Reviewed all 33 relevant Hex commits through e8393fe6. Imported the microphone capability check with silent rechecks, Cohere quote cleanup, the bilingual route regression test and five Polish word forms. See ios/docs/upstream.md for the full list. The German baseline failed on ss → ß before the sync. Follow-up in zvukey-agrx.

## Evidence

The optimized simulator run passed 103 tests with three opt-in skips. Both deterministic replays matched all 6,002 English and 6,505 Polish outputs, with the optional model disabled and with fallback when absent. All 25 script tests passed. The original Polish list plus five words reproduced the new file byte for byte. The capture page probed four API combinations without requesting audio. Source and built-bundle privacy audits passed, and the local build branch merged cleanly in a trial tree. No new SwiftLint findings against the tracked baseline.

Physical microphone testing and TestFlight delivery are separate from this sync.
