---
# zvukey-qyc1
title: TestFlight build 21 — Model download progress
status: in-progress
type: milestone
priority: normal
created_at: 2026-12-31T17:54:24Z
updated_at: 2026-12-31T20:54:16Z
---

Build 21 fixes the download indicator reported in zvukey-r5r2. See the [tester instructions](../ios/docs/testflight.md#what-to-test-in-build-21). Keep App Store submission separate (zvukey-o3yw).

- [ ] Confirm the tested main commit, signed app and extension IDs, profiles, privacy, icon, symbols and correct build number.
- [ ] Verify the signed file and completed upload with Apple, then confirm the valid build.
- [ ] Verify English and Russian notes, both tester groups, review, automatic notifications and the public link.

## Device checks to carry forward

- [ ] Install over build 20 on an iPhone. Include upgrades from builds 17–19. Verify existing keyboard layouts, saved models, diagnostics consent and the app model. Try Fix Layout, Undo, Russian autocorrect and Quick Fix in another app.
- [ ] Use build 20’s [GigaAM Dev test](../ios/docs/testflight.md#compare-gigaam-dev-recordings-in-build-20) in a separate text app on an older iPhone (zvukey-1un4). Record Full or Reused, verification, loading, recognition, Stop to result, memory warnings, restarts and heat. Check repair and cancellation. Leave out recordings and private messages.
- [ ] Compare Rumble 2 Flash and GigaAM Dev on a lower-memory iPhone (zvukey-1un4). Check English spoken with a Russian accent, a fan alone, quiet speech, eight seconds and longer clips. Confirm Apple fallback in the same language, without truncation. Check app switching, the compact bar, offline recognition, keyboard restarts and heat. Keep both experiments optional.
- [ ] With TinyASR Lite on an older iPhone, test Russian, English and Ukrainian separately in Notes. Check cold and warm runs, long and short recordings, cancellation and interruptions. Test switching to Rumble and back without deleting a pack.
- [ ] With spoken VoiceOver, check Model files, keyboard copy removal, English and Russian keys on both halves, including ё and ъ (zvukey-uzw7). On the compact bar verify that only visible controls receive focus and audio starts the recording timer.
- [ ] Compare guided dictation runs only when the recognizer, location and fallback reason match. Record time after Stop and memory warnings. Track Compact Ultra (zvukey-78f7) separately from smaller app models (zvukey-3sef). Omit recordings and private text from reports.
- [ ] On full and split keyboards try the optional Delete slider. Check preview, reversal, changing fields and ordinary deletion with the switch off.
- [ ] Choose the candidate, run release checks, verify the exact processed build, both translations and both TestFlight groups.
