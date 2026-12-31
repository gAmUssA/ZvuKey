---
# zvukey-r5r2
title: Triage TestFlight feedback after build 20
status: completed
type: task
priority: normal
created_at: 2026-12-31T19:53:58Z
updated_at: 2026-12-31T20:05:33Z
parent: zvukey-qyc1
---

Review screenshot and crash feedback through the App Store Connect API. Keep tester identities, private text, attachments and logs out of the repository.

- [x] Check all available ZvuKey feedback and build dates, including earlier reports.
- [x] Compare the reports with build 20 and check for reproducible behavior.
- [x] Record what needs attention, potential remedies and limits without changing the app or contacting testers.

## Summary of Changes

On 2026-12-31 the App Store Connect API showed five screenshot-feedback entries with three attachments and no submitted crashes across 20 builds. Checked both lists against Apple's separate relationship endpoints. Four entries were the build 12 reports from zvukey-scbj. Builds 13 and 14 addressed model selection, the keypad, settings and key flicks. The existing phone checks remain open. One new entry on build 20 reported that the GigaAM Multilingual v2 download stayed at 0% on Wi-Fi.

### Reproduction

On an isolated iPhone 15 Pro simulator running iOS 27.0, I opened Dictation → Russian and English in a debug build with the same app sources as [build 20](https://github.com/gAmUssA/ZvuKey/commit/3a9c3b339ac028b8e9d6bc03c85dbe0744e64eae). The settings shortcut opened the page with no synthetic GigaAM state. Choosing Wi-Fi only started a real download. Progress still read 0% with over 620 MB on disk. The 827,548,800-byte file passed the pinned size and digest checks and appeared under Installed. Use selected it and the status changed to Ready to dictate in the app. The screenshot alone cannot establish whether the tester also encountered a network stall.

### Cause and scope

[ModelDownload.fetch](../ios/HEXMobile/ModelDownload.swift#L19-L30) uses the async URLSession download method. In a separate simulator comparison with the same 29,259,673-byte Russian punctuation file, the unchanged helper reported only its final 1.0. The async calls delivered no didWriteData events with the observer on either the task or session. An explicit download task with a session delegate delivered 107 write events and 99 intermediate percentages. All copies passed verification. Cancellation at about 3.2 MB returned one cancellation and no completed file. A retry verified the file.

The missing callbacks also bypass the [early size cutoff](../ios/HEXMobile/ModelDownload.swift#L45-L56). A controlled request with a deliberately low 1 MB limit reached final validation with the full test file. Installation still requires separate integrity checks. The same helper serves GigaAM Dev, TinyASR Lite, Rumble, Compact Ultra, Russian grammar and punctuation. Only Multilingual has a new tester report.

### Build 21 recommendation

Prioritize the shared downloader. Use an explicit URLSessionDownloadTask with URLSessionDownloadDelegate, forward cancellation, own the temporary file before the delegate returns, and finish once. Keep the current network opt-in and file verification. Show Connecting until the first bytes arrive, then transferred bytes and percentage, followed by Verifying. Offer a useful retry message when transfers actually stop.

Require a multi-chunk regression test with an intermediate update, cancellation, retry and early rejection of oversize data. Check Wi-Fi only and mobile data controls on a physical phone. Sixteen focused tests passed with no skips, but the existing tests do not exercise live intermediate progress. This was an investigation only. No product changes, distribution or tester contact.
