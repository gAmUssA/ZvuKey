---
# zvukey-1un4
title: Measure Rumble and GigaAM Dev on a lower-memory iPhone
status: todo
type: task
priority: normal
created_at: 2026-12-31T03:02:50Z
updated_at: 2026-12-31T16:21:59Z
parent: zvukey-xm4d
---

Follow up zvukey-uswj and zvukey-1otb on real hardware. Test after upgrading from build 18. Avoid recording private speech. Share only model, elapsed time, fallback and the observed behavior.

- [ ] With only GigaAM Dev installed and the mic session off, try a fan alone, keys and a running motor in Notes. Try quiet да, нет and full English with a Russian accent. Compare memory, cold and warm time after Stop and retry with the previous build.
- [ ] Install Rumble on Wi-Fi. Select Russian, then English. Test a short phrase, switching languages, eight seconds and over eight seconds. Check diagnostics for the actual engine and reason for any fallback. Compare the same English sentence against TinyASR Lite.
- [ ] Test low memory, a protected field, interruptions and a changed field. Check the app session, English once, optional diagnostics, cancellation and removal. Confirm no transcript is inserted after cancellation and no new network requirement appears.
- [ ] Record whether Rumble fits the extension and remains useful before changing defaults. Include thermal behavior and battery use.

## GigaAM verification on older phones

Use the [CopeyKey observations](../ios/docs/gigaam-keyboard-reference.md) and [paired simulator checks](../ios/benchmark/dictation/older-iphones.md#gigaam-dev-in-the-keyboard) to plan the comparison. The fork’s Dev-only profile forces a different routing policy. Check its Multilingual handoff expectation before using that profile as a control.

- [ ] Measure repeated verification separately from mapping and inference with identical synthetic speech in the same keyboard process. Compare against verification reuse only, with the model released after every turn. Record Stop to insertion, available memory, peak and idle footprint, app switches and restarts. Keep timing opt-in and content-free.
- [x] Before testing a cache on a phone, verify replacement, repair, removal, same-size corruption, symlinks and cancellation. Keep install verification, opt-in, the speech check, the current memory limits and complete-result behavior. Test retention or shorter windows separately.

The [ZvuKey simulator comparison](../ios/benchmark/dictation/older-iphones.md#zvukey-before-and-after) and zvukey-dhfl cover the cache safeguards. For the hardware pass, use [Keyboard diagnostics](../ios/docs/dictation.md#keyboard-diagnostics) to distinguish Full and Reused. Compare only local GigaAM Dev keyboard results. Restarting the keyboard or re-enabling Dev should cause a full check.
