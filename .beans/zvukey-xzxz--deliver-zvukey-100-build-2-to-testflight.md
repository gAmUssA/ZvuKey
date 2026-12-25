---
# zvukey-xzxz
title: Deliver ZvuKey 1.0.0 build 2 to TestFlight
status: completed
type: task
priority: normal
created_at: 2026-12-20T02:49:20Z
updated_at: 2026-12-25T16:49:47Z
parent: zvukey-wefc
---

Ship the tested microphone artwork and GigaAM first-tap fix to the existing TestFlight audience. Keep build 1 available.

- [x] Verify release inputs and sign the app and both extensions
- [x] Validate the signed package and upload build 2 once
- [x] Confirm Apple processing and distribution to the internal and public beta groups

## Delivery

The signed release contains the new microphone key and the GigaAM first-tap fix. All 1,473 selected simulator tests passed, with 21 optional tests skipped. The 10 Fastlane tests passed. The three distribution signatures, profiles, identifiers, entitlements and dSYMs matched. The app icon matched the tested archive. Name and privacy checks passed on source and the signed package.

Xcode confirmed one successful upload to App Store Connect on 2026-12-20 at 02:54 UTC. As in build 1, the prebuilt CTranscribe framework lacked its dSYM. The original archive and signing artifacts remain local.

## TestFlight

After sign-in, build 2 was already available to ZvuKey Internal and ZvuKey Public Beta. Saved English and Russian What to Test notes and confirmed that both persisted after a reload. Both group pages showed Testing for builds 1 and 2. Verified one internal tester and the existing 1,000-tester public link. No new invitations, duplicate uploads or App Store submission.

## Summary of Changes

Delivered 1.0.0 (2) to the existing internal and public TestFlight groups. Both builds remained available. Verified the live English and Russian product pages, matching public invitation, QR image and all 13 production responses. No physical iPhone or live microphone tests were performed during delivery.
