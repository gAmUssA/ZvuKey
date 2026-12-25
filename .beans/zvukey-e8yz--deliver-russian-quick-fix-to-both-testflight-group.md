---
# zvukey-e8yz
title: Deliver Russian Quick Fix to both TestFlight groups
status: completed
type: task
priority: normal
created_at: 2026-12-21T23:37:57Z
updated_at: 2026-12-25T16:49:58Z
parent: zvukey-nfny
---

Deliver the on-device Russian Quick Fix from zvukey-shei as ZvuKey 1.0.0 (6) through Fastlane. Keep the existing internal and public TestFlight groups, invite link and cap. No production submission.

- [x] Verify app identity, build availability, signing and App Store Connect API access.
- [x] Check the published pack and prepare English and Russian What to Test for the release candidate.
- [x] Verify the signed archive, IPA and symbols.
- [x] Upload once, verify processing and check both localized notes via the API.
- [x] Verify testing for both approved groups and check the public invitation.

PR #12 merged into main at 431f9ade65c9f5994bbb2fd805aecf3a1b42422d with the exact tested tree. Both release and research builds passed, along with 1,602 simulator tests and 17 opt-in skips, both English typing replays, synthetic GigaAM and streaming checks. No GitHub push workflows apply. No new SwiftLint findings. The existing audio-session test warning is tracked separately.

The public ru-grammar-v1 release points to the merge. Compared the unauthenticated downloads with all three local files, including SHA-256 3bcef150c0339d86e3b184f8bbcdf3d331150c70c2f168e7e4d65028e2dd5076 for the 102,449,662-byte ZIP. All 61 focused simulator tests passed without skips, including the actual published download, Proofbird inference, removal and fallback. English and Russian notes are staged. The private integration passed all 124 Fastlane assertions.

The final source includes PR #13 at 7a9fa906206a18ab17c90d313c54a1c30663a8ff. An installed-keyboard test with Full Access off found and verified the fix for the practice editor (zvukey-ixb6). All four practice examples, the GitHub download during editing, previews, Apply, Undo and dismissal passed. The full suite now passes 1,604 tests with 16 opt-in skips, including a successful public download. The two final English replays matched each other and the earlier post-change runs. Only one proper name varied in case across the two original baseline runs. The personal test configuration passed 203 checks and the extra Dev-only check passed on its own.

Fastlane exported the 56,754,848-byte IPA. Verified iOS 18 minimum, version 1.0.0 (6), all three signatures, distribution profiles and dSYMs, app and keyboard shared container, translated UI, Proofbird runtime isolation and the absence of model weights in the archive and IPA.

Fastlane uploaded the verified IPA once with the App Store Connect API key. The uploaded file matched the 56,754,848-byte IPA size. Apple marked 1.0.0 (6) VALID. The English (1,585 characters) and Russian (1,926 characters) What to Test notes matched exactly after upload.

Verified 1.0.0 (6) from both the build and the two group endpoints after submitting it for Beta App Review. ZvuKey Internal and ZvuKey Public Beta both have IN_BETA_TESTING with notifications enabled. The public invitation still has its 1,000-person cap. Anonymous iPhone and Mac requests returned HTTP 200 and offered to join ZvuKey.

## Summary of Changes

Released ZvuKey 1.0.0 (6) to the existing internal and public TestFlight groups with English and Russian test notes. The App Store Connect upload reached COMPLETE with no warnings or errors and links to the same valid build. No production submission. The public pack, license notices and checksums are available on the ru-grammar-v1 release.

Kept the signing checkout private. Saved the archive, symbols, IPA, test evidence and local receipt. Updated the TestFlight guide with download checks, phone examples and the next unused build number at the time of release. Keyboard memory and latency with Proofbird still need a physical iPhone check.
