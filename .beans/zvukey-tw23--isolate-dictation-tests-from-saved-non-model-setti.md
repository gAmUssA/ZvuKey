---
# zvukey-tw23
title: Isolate dictation tests from saved non-model settings
status: todo
type: bug
created_at: 2026-12-25T20:17:32Z
updated_at: 2026-12-25T20:17:32Z
---

Found while verifying build 13. The settings screenshot scene `settings-keyboard-on` turns on Voice Isolation, translation and typing logs in the simulator's App Group. Tests that build a controller or an audio session read those saved switches, so for example `DictationControllerTests.testRussianReviewIsCapturedOnceAndLeavesTheDeliveredTranscriptAlone` then fails on that simulator. zvukey-nbkp isolated only model settings. Erasing the simulator is the workaround.

- [ ] Pass the remaining dictation settings into the controller, pipeline and audio session tests.
- [ ] Run those suites before and after `settings-keyboard-on` with the same result.
