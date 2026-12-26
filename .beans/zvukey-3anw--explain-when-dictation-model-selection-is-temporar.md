---
# zvukey-3anw
title: Explain when dictation model selection is temporarily unavailable
status: in-progress
type: bug
priority: high
created_at: 2026-12-25T15:24:36Z
updated_at: 2026-12-26T04:13:36Z
parent: zvukey-60c7
---

Build 12 TestFlight triage in zvukey-scbj. The tester confirmed that the Russian and English picker became usable again after selecting Standard speech models. The checkmark appears immediately, but the page gives no explanation while the controls are disabled. The duration on the phone is unknown. The keyboard copy switch can stay on because it tracks availability separately.

- [ ] In a normal launch with GigaAM Dev selected and Parakeet Ultra available, switch to Standard speech models. Confirm the busy state explains which model is preparing, including when there is no progress fraction. Distinguish active capture, permission, transcription and verification waits.
- [x] Make the active choice and path back clear. When selection is safe, Use on the installed Dev card should work without a second download, losing the shared copy or leaving the page. Keep protection during recording and in-flight work.
- [ ] Verify first use, a warm repeat, failure, interruption and recovery on device. Cover keyboard copy on and off, English and Russian copy and accessible status changes.

## Progress, 2026-12-25

- The Russian and English page starts with a status card: the model in use or getting ready, its step, a share only when the engine reports one, and a separate reason for permission, recording, transcription and verification of the keyboard copy.
- Another installed model can be chosen while one loads. The controller already cancelled the replaced load. The page alone blocked it. Remove and the keyboard switch still wait.
- `SpeechModelActivityTests` covers each reason and Dev → Standard → Dev during a held load: no download starts and the keyboard copy stays. With the old blocking rule two of its tests fail.
- Simulator screens checked in English and Russian and at an accessibility text size through `settings-dictation-gigaam-<state>`.
- Open: the normal launch with real Dev and Ultra weights, and every on-device check in the last item. The simulator can't show load time or memory pressure of the real models.

## Phone follow-up

Model status shipped in build 13. The comparison view shipped in build 14. Keep the phone checks open for the next dictation build.

- [ ] Verify model switching with saved preferences and clean settings in both English and Russian on a physical iPhone.
