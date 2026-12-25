---
# zvukey-scbj
title: Triage ZvuKey TestFlight feedback after build 12
status: completed
type: task
priority: normal
created_at: 2026-12-25T15:12:26Z
updated_at: 2026-12-25T16:50:12Z
parent: zvukey-ount
---

Review tester submissions through the read-only App Store Connect API. Keep names, contact information, private typing, screenshots and raw crash logs out of Git.

- [x] Check both feedback inboxes across available ZvuKey builds and verify counts.
- [x] Read the evidence, distinguish build 12 from previous versions and check each actionable report against the shipped behavior.
- [x] Record prioritized findings and limits for the next release without changing the app or contacting testers.

## Summary of Changes

On December 25, 2026 the two App Store Connect feedback inboxes covered four comments, two attachments and zero submitted crash reports across available builds. All four submissions were for 1.0.0 (12) on the same iPhone Duo and iOS 27.2.1 configuration. The number of distinct testers is unknown. No one reported on Compact Ultra accuracy or speed on older phones in these submissions.

1. Prioritize model switching (zvukey-3anw). Choosing Standard speech models can make the installed GigaAM Dev controls look permanently locked. The page shows the selection immediately without explaining the wait. The keyboard copy switch controls availability and can remain on. After preparation finishes, tapping Use under GigaAM Dev restores the previous choice.
2. Offer an on-demand keypad in ordinary text fields and a full keypad under each thumb when split (zvukey-cj7m). The existing wide split layout deliberately places one pad on the right. One keyboard when unfolded centers it but joins letters too.
3. Add downward flicks for English and Russian symbols (zvukey-i90k). English already supports holding the hinted key. The flick path currently requires a docked iPad keyboard.
4. Simplify Settings (zvukey-j8d7). Show the active model in Dictation and separate everyday choices from optional downloads and advanced controls.

## Verification and limits

Checked both attachments privately, the build 12 source and the existing keyboard test results. A normal debug launch of those sources on a clean iPhone 13 Pro Max simulator running iOS 27.0 reproduced a temporary lock with Dev and Ultra installed and the keyboard copy enabled. After switching to Standard, Use was disabled at 9.68 seconds and available by 19.46 seconds. Use restored Dev. On a warm repeat, Use was available at the first check. These timings cover one simulator run only. In a follow-up, the tester confirmed that the controls eventually became available again on the phone. The tester did not report the duration.

An independent idle-state check on an iOS 27.1 Duo simulator showed the choice was reversible with the keyboard copy off and on. That temporary simulator reported a data migration warning at boot, so the live switch test used a clean simulator. Removed both temporary devices and verified that the original simulator inventory and states match. No tester contact, distribution or app changes.
