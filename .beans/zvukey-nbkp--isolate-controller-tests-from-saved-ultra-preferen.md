---
# zvukey-nbkp
title: Isolate controller tests from saved Ultra preferences
status: todo
type: bug
priority: normal
created_at: 2026-12-25T00:48:58Z
updated_at: 2026-12-25T16:50:15Z
parent: zvukey-3tgm
---

While verifying build 12 (zvukey-mu4u), the interactive setup left regular Parakeet Ultra on and Compact Ultra off in the test host App Group. DictationControllerTests.testTurningMultilingualParakeetOnOrOffPreparesAgainOnceIdle expects the shared Ultra switch to be off. It produced one factory call instead of two with a complete local model and again when that model was absent. The same test passed on a fresh simulator. A missing regular model also triggered repeated background download attempts and rate limiting. The release run uses a separate fresh simulator.

- [ ] Give model preparation and cleanup in the controller tests isolated settings and temporary model storage.
- [ ] Exercise both switch states and interrupted setup with controlled fixtures and no unrequested network traffic.
- [ ] Check that the same tests pass before and after the interactive trial without modifying the original App Group.
