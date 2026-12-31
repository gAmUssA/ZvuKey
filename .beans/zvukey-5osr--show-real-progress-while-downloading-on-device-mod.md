---
# zvukey-5osr
title: Show real progress while downloading on-device models
status: completed
type: bug
priority: high
created_at: 2026-12-31T20:37:30Z
updated_at: 2026-12-31T21:01:40Z
parent: zvukey-qyc1
---

Fix zvukey-r5r2 from build 20 in the shared model download path. ModelDownload is the only network writer. GigaAM, Compact Ultra, TinyASR, Rumble, Russian grammar and punctuation installers consume its local file and progress events. Keep the network policy and the size, digest and publication checks. Status views consume those same progress values. No settings or model format changes.

- [x] Reproduce missing intermediate events with a failing regression test.
- [x] Restore transfer callbacks, enforce size and timeout limits, and exercise cancellation, retry and cleanup.
- [x] Show connecting, downloaded bytes and verification in the relevant model controls. Update the app notes and tester guide.
- [x] Verify a live model transfer, run simulator and release checks and confirm that app and keyboard remain compatible.

## Summary of Changes

Replaced the shared async download convenience call with an explicit download task. A session delegate reports bytes, rejects oversize responses, and takes ownership of the temporary file before URLSession removes it. Cancellation reaches the network task. The caller retains control of verification and installation. Timeouts, connection loss and restricted networks get retry guidance.

The app shows Connecting, transferred and total sizes, percent and verification for GigaAM, Compact Ultra, TinyASR Lite, Rumble, Russian grammar and punctuation. The first transfer updates the file summary. Retrying the same GigaAM model ignores late updates from the previous attempt. Added English, Russian and Simplified Chinese copy, release notes and [phone checks](../ios/docs/testflight.md#check-download-progress-in-build-21).

The new regression test failed against the old transfer path and passed after the fix. All 71 focused tests passed. In an iPhone 15 Pro simulator, a real Multilingual transfer displayed 379.4 MB at 46% and 786.6 MB at 95%, then verified and became available. Cancel and retry worked. The installed model matched its pinned size and digest. The Russian screen showed 102.3 MB at 40% during a verified Dev download without replacing the selected model. No physical phone measurements.

The standard Fastlane simulator run passed 1,912 tests with 52 conditional skips. Both live Russian pack download tests passed. The unsigned Release archive passed branding and binary privacy checks. See the build 21 milestone for final distribution evidence.
