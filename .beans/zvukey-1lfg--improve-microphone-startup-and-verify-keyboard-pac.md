---
# zvukey-1lfg
title: Improve microphone startup and verify keyboard packages
status: completed
type: task
priority: normal
created_at: 2026-12-30T03:40:06Z
updated_at: 2026-12-30T04:21:33Z
parent: zvukey-7gjd
---

Implement the selected items in zvukey-tuyg without changing model choice, capture permissions or warm handoff semantics.

- [x] Use the active local capture to enable early Done on both keyboard surfaces, with honest starting feedback and immediate cancellation.
- [x] Validate compiled keyboard metadata on both archive types and test invalid launch contracts.
- [x] Add internal and compressed memory readings to existing debug-only numeric samples.
- [x] Document the picks, run the iPhone suite, compare both typing configurations, verify the built extension and run both unsigned archive checks.

Archive validation now rejects invalid and missing keys before export and checks the exported IPA too. A bad package type went undetected before the change. All 13 Fastlane tests passed (158 assertions) and the existing unsigned standard and Compact Ultra build 18 archives passed the new check and binary privacy audit.

Synthetic Russian, English and Ukrainian clips passed TinyASR, including a long pause and immediate reuse after cancellation. GigaAM and Dev passed Russian fixture tests. The full simulator run had 1,860 passes, 35 skips and zero failures. Diagnostic formatting distinguishes unavailable memory readings from zero.

Simulator touch checks confirmed Done on both local startup surfaces, only once. Both app-starting scenes allow Cancel while waiting for audio. The initial compact overlay exposed a hidden Dictate button above Done to accessibility. Removing inactive controls restored the hit target while keeping the transitions.

With the optional Russian packs, render tests and 288 English spelling clips included, 1,879 iPhone tests passed and 16 opt-in cases skipped. The two deterministic English replays and real-thumb checks passed. For each flag (0 and 1), all 6,002 outputs, ordered suggestion digests and scores matched the corresponding fresh or warm baseline with the optional context model absent. The two unsigned build 18 variants passed compiled bundle and privacy checks. The 18 Compact Ultra warning locations matched pinned FluidAudio and are tracked in zvukey-l4ip.

## Summary of Changes

Enabled Done for a matching local capture during startup. Both keyboard sizes keep Cancel available and avoid claiming that audio is flowing before it arrives. Added compiled keyboard metadata checks in Fastlane and debug-only internal and compressed memory counts. Updated the upstream checkpoint, license notice, test instructions and dictation guide. No Apple signing or distribution.
