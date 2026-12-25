---
# zvukey-nbkp
title: Isolate controller tests from saved Ultra preferences
status: completed
type: bug
priority: normal
created_at: 2026-12-25T00:48:58Z
updated_at: 2026-12-25T19:14:02Z
parent: zvukey-3tgm
---

While verifying build 12 (zvukey-mu4u), the interactive setup left regular Parakeet Ultra on and Compact Ultra off in the test host App Group. DictationControllerTests.testTurningMultilingualParakeetOnOrOffPreparesAgainOnceIdle expects the shared Ultra switch to be off. It produced one factory call instead of two with a complete local model and again when that model was absent. The same test passed on a fresh simulator. A missing regular model also triggered repeated background download attempts and rate limiting. The release run uses a separate fresh simulator.

- [x] Give model preparation and cleanup in the controller tests isolated settings and temporary model storage.
- [x] Exercise both switch states and interrupted setup with controlled fixtures and no unrequested network traffic.
- [x] Check that the same tests pass before and after the interactive trial without modifying the original App Group.

## Summary of Changes

`SpeechModelEnvironment` now carries the preferences, load guards, model folders, downloads and engine factories that `DictationController` used to read from the App Group. The app keeps the same defaults and storage keys. All 61 test controllers use `IsolatedSpeechModels`, with their own defaults suite, a temporary folder and downloads that only count their starts. `SpeechModelIsolationTests` covers Ultra on with and without its files, off, a partial download, two interrupted loads, a failed load and removal of the unpicked model.

## Evidence

On an iOS 27.0 iPhone 17 Pro simulator, the debug scenes seeded the App Group with Ultra on, first with a complete stub and then without files. The controller suites passed in both states. Comparing the App Group before and after showed no change to model settings or files. The only difference was the key order inside the test host's own offline keyboard snapshot.

With the isolation removed from `testTurningMultilingualParakeetOnOrOffPreparesAgainOnceIdle`, the seeded run failed with one factory call instead of two and downloaded about 29 MB of real decoder weights. That is the reported failure.
