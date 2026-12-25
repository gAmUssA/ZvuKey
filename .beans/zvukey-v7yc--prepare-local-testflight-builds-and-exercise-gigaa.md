---
# zvukey-v7yc
title: Prepare local TestFlight builds and exercise GigaAM Dev
status: completed
type: feature
priority: normal
created_at: 2026-12-19T17:20:23Z
updated_at: 2026-12-25T16:49:45Z
parent: zvukey-jxzh
---

Prepare one ZvuKey app with both optional recognizers. Keep the Simulator check and unsigned archive independent of later signing and upload. No Apple account changes, upload, signing or remote Git changes during this task.

- [x] Confirm current signing, version and privacy requirements across all three targets.
- [x] Set io.gamov.zvukey and verify the keyboard, widgets, App Group and handoff URL.
- [x] Exercise GigaAM Dev by itself with synthetic Russian speech.
- [x] Add reproducible Fastlane verification, unsigned archive and separate signed delivery commands.
- [x] Test the workflow, protected inputs and version checks offline.
- [x] Verify the simulator suite and inspect the unsigned archive. Document local use and the remaining device steps.

## Summary

- Adopted the io.gamov.zvukey release identity and exercised both personal project modes.
- Added local Fastlane verification, an optional Dev-only synthetic speech check, unsigned and signed archives, and an explicit upload command. The signed and upload paths use simulated artifacts in the tests.
- Checked the unsigned 1.0.0 (1) archive for the app, keyboard and widgets. Both real local models and their keyboard handoffs passed on the simulator. The expanded suite passed 1,474 tests with 16 optional skips and no failures. All 56 focused tests passed with Swift warnings as errors on the project targets.
- The deterministic English replay and real-thumb checks passed with both neural settings and the optional private model absent. The noisy word error rate stayed at 4.05%. The name capitalization variation was also present in the baseline.
- No signing, installation on a phone, account changes or uploads. Follow [the guide](../ios/docs/testflight.md) for the remaining hardware and delivery checks. See [ADR 0002](../docs/adr/0002-fastlane-testflight.md).
