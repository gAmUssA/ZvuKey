---
# zvukey-xm4d
title: TestFlight build 20 — Feedback and device checks
status: draft
type: milestone
priority: normal
created_at: 2026-12-31T04:31:22Z
updated_at: 2026-12-31T04:31:22Z
---

Use feedback from [build 19](../ios/docs/testflight.md#try-rumble-and-gigaam-dev-in-build-19) to choose the next beta. Build 20 is provisional. Keep App Store submission separate (zvukey-o3yw).

- [ ] Install over build 18 on an iPhone. Verify existing keyboard layouts, saved models, diagnostics consent and the app model. Include an upgrade from build 17 or earlier. Try Fix Layout, Undo, Russian autocorrect and Quick Fix in another app.
- [ ] Compare Rumble 2 Flash and GigaAM Dev on a lower-memory iPhone (zvukey-1un4). Check English spoken with a Russian accent, a fan alone, quiet speech, eight seconds and longer clips. Confirm Apple fallback in the same language, without truncation. Check app switching, the compact bar, offline recognition, keyboard restarts and heat. Keep both experiments optional.
- [ ] With TinyASR Lite on an older iPhone, test Russian, English and Ukrainian separately in Notes. Check cold and warm runs, long and short recordings, cancellation and interruptions. Test switching to Rumble and back without deleting a pack.
- [ ] With spoken VoiceOver, check Model files, keyboard copy removal, English and Russian keys on both halves, including ё and ъ (zvukey-uzw7). On the compact bar verify that only visible controls receive focus and audio starts the recording timer.
- [ ] Compare guided dictation runs only when the recognizer, location and fallback reason match. Record time after Stop and memory warnings. Track Compact Ultra (zvukey-78f7) separately from smaller app models (zvukey-3sef). Omit recordings and private text from reports.
- [ ] On full and split keyboards try the optional Delete slider. Check preview, reversal, changing fields and ordinary deletion with the switch off.
- [ ] Choose the candidate, run release checks, verify the exact processed build, both translations and both TestFlight groups.
