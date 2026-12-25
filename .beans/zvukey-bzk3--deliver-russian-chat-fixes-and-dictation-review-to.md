---
# zvukey-bzk3
title: Deliver Russian chat fixes and dictation review to TestFlight
status: completed
type: task
priority: high
created_at: 2026-12-22T13:22:22Z
updated_at: 2026-12-25T16:50:00Z
parent: zvukey-skif
---

Release the verified changes through 8d17fcdc to the two existing ZvuKey groups. Keep signing inputs and delivery receipts local. Preserve the App Group, public link, tester cap and the owner’s icon.

- [x] Check the Fastlane API key, app identity, groups, next build number, profiles and both public language packs.
- [x] Integrate the verified main branch into the local signing branch. Run the personal build checks and prepare English and Russian What to Test notes.
- [x] Verify the signed export, app and extensions, privacy checks and matching symbols.
- [x] Upload the checked IPA once. Verify processing and both localized notes.
- [x] Verify internal testing, public beta review, the invitation and both group memberships.

Confirmed the existing iOS app, both groups and the 1,000-person public link through Fastlane and the App Store Connect API. Version 1.0.0 (6) was testing in both groups and there was no build or upload for 7. Matched all three development and distribution profiles to local signing identities. The live GitHub grammar and Hugging Face punctuation installer tests passed. The grammar ZIP, all six entries and the two RUPunct inputs matched their pinned sizes and SHA-256 hashes.

Merged the tested public main (8d17fcdc, PRs #14 and #15) into the local signing branch at b338a5c9. Kept the owner’s app icon unchanged. Moved an old ignored lint fixture outside the project so the source privacy audit could resolve the only project configuration. XcodeGen, branding, source isolation and all 124 Fastlane assertions passed.

Fastlane verify on a dedicated iOS 27.0 iPhone simulator passed 1,644 tests with 19 opt-in skips. The separate GigaAM Dev-only download and synthetic app and keyboard dictation test passed with no skips. Both checkers matched their own sentence results on all 376 lowercase chat pairs and preserved 384 controls. They matched 138 of 257 errors without a pack and 205 with Proofbird. The existing AVAudioSession test warning remains tracked in zvukey-1gr2. Prepared English and Russian tester notes and exercised the metadata and assignment logic against a fixture.

Fastlane build_beta created the signed 56,914,768-byte IPA. Release compilation and the archive and export privacy audits passed. Verified bundle IDs, build 1.0.0 (7), iOS 18 minimum, all three signatures, entitlements, matching arm64 dSYMs, the shared App Group and Russian localizations. The signed keyboard contains the chat rules, Proofbird and punctuation runtime without embedded model weights or private inputs. Xcode’s export created one empty Apple reservation. Its ID and creation time matched the local export, with no files or upload date.

Fastlane uploaded the verified IPA exactly once using the App Store Connect API key. Apple completed delivery with no errors or warnings and linked the matching upload to the valid 1.0.0 (7) build. The IPA asset size matched. Saved and read back What to Test in English (1,486 characters) and Russian (1,647 characters) before assignment.

Submitted build 7 for Beta App Review and verified IN_BETA_TESTING for internal and external testing. Both group endpoints include build 7. Apple returned the exact localized notes. Notifications are enabled. Both unauthenticated iPhone and Mac requests returned HTTP 200 and offered to join ZvuKey with the existing public link. The 1,000-tester limit and group settings are unchanged.

## Summary of Changes

Released ZvuKey 1.0.0 (7) to ZvuKey Internal and ZvuKey Public Beta. The release covers unpunctuated Russian chat messages in Quick Fix and optional review after dictation. Kept the archive, symbols, IPA, localized notes and delivery receipt private. Updated the local TestFlight guide with current examples and the next build number. Removed only the dedicated simulator. No production submission.

Simulator coverage includes an unsent Messages draft. The actual Telegram field, keyboard memory and latency still need testing on an iPhone.
