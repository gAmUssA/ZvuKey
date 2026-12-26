---
# zvukey-351w
title: Teach downward key flicks in Try ZvuKey
status: completed
type: feature
priority: normal
created_at: 2026-12-26T02:16:15Z
updated_at: 2026-12-26T03:58:28Z
parent: zvukey-9q03
---

Offer a short, optional practice lesson with the current keyboard and an accessible alternative. Keep the live extension clear.

- [x] Connect examples, feedback and the alternative to practice without changing keyboard settings.
- [x] Test English, Russian, alternate hints, layouts and unavailable gestures.
- [x] Verify practice in the simulator and update the build 14 phone checklist.

## Summary of Changes

Added a seventh Try ZvuKey lesson before optional dictation, using the actual hints and the practice field. A button inserts the example without requiring a gesture or changing settings. Only the opted-in field receives the engine’s committed flick event.

On the iPhone 17e simulator, a short pull originally dragged the sheet. A non-cancelling pan on the practice keys now keeps those touches in the plane. Verified e → 3, ю → —, left hints, a → @ with the number row and the alternative with Key flicks off. The retry button measures 44 points high. The 55 focused tests passed. The build 14 checklist includes physical iPhone and VoiceOver checks.
