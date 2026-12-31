---
# zvukey-1un4
title: Measure Rumble and GigaAM Dev on a lower-memory iPhone
status: todo
type: task
priority: normal
created_at: 2026-12-31T03:02:50Z
updated_at: 2026-12-31T04:33:07Z
parent: zvukey-xm4d
---

Follow up zvukey-uswj and zvukey-1otb on real hardware. Test after upgrading from build 18. Avoid recording private speech. Share only model, elapsed time, fallback and the observed behavior.

- [ ] With only GigaAM Dev installed and the mic session off, try a fan alone, keys and a running motor in Notes. Try quiet да, нет and full English with a Russian accent. Compare memory, cold and warm time after Stop and retry with the previous build.
- [ ] Install Rumble on Wi-Fi. Select Russian, then English. Test a short phrase, switching languages, eight seconds and over eight seconds. Check diagnostics for the actual engine and reason for any fallback. Compare the same English sentence against TinyASR Lite.
- [ ] Test low memory, a protected field, interruptions and a changed field. Check the app session, English once, optional diagnostics, cancellation and removal. Confirm no transcript is inserted after cancellation and no new network requirement appears.
- [ ] Record whether Rumble fits the extension and remains useful before changing defaults. Include thermal behavior and battery use.
