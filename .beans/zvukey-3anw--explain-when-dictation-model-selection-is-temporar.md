---
# zvukey-3anw
title: Explain when dictation model selection is temporarily unavailable
status: todo
type: bug
priority: high
created_at: 2026-12-25T15:24:36Z
updated_at: 2026-12-25T15:24:36Z
---

Build 12 TestFlight triage in zvukey-scbj. Selecting Standard speech models can leave the entire Russian and English picker greyed out with no explanation. The standard checkmark appears immediately. The keyboard copy switch can stay on because it tracks availability separately.

- [ ] In a normal launch with GigaAM Dev selected and Parakeet Ultra available, switch to Standard speech models. Confirm the busy state explains which model is preparing, including when there is no progress fraction. Distinguish active capture, permission, transcription and verification waits.
- [ ] Make the active choice and path back clear. When selection is safe, Use on the installed Dev card should work without a second download, losing the shared copy or leaving the page. Keep protection during recording and in-flight work.
- [ ] Verify first use, a warm repeat, failure, interruption and recovery on device. Cover keyboard copy on and off, English and Russian copy and accessible status changes.
