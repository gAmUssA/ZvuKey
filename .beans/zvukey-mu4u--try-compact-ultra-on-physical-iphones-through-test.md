---
# zvukey-mu4u
title: Try Compact Ultra on physical iPhones through TestFlight
status: completed
type: feature
priority: high
created_at: 2026-12-24T23:55:59Z
updated_at: 2026-12-25T16:50:12Z
parent: zvukey-ount
---

Test the encoder and inline path proposed in draft #22 at 08a6f420 in a private release build. Keep the public PR open pending device measurements. See zvukey-rohv for the control.

- [x] Verify the release baseline, model provenance and packaging.
- [x] Stage the tested FluidAudio patches for project generation and Fastlane.
- [x] Implement an optional verified install and explicit opt-in with safe fallback.
- [x] Explain support, trade-offs and the actual engine in the app and test notes.
- [x] Exercise real model inference, regression checks, simulator UI and signed archive.
- [x] Deliver to TestFlight and confirm processing, notes, groups and public availability.

## Trial scope

[ADR 0010](../docs/adr/0010-optional-compact-ultra-trial.md) records the build switch, App Group contract and rollback. The app verifies and compiles the optional encoder and writes the versioned completion receipt. The keyboard reads only that completed generation after explicit opt-in. Its existing result consumer shows the recognizer that produced the text. Trial loads have their own interruption counter and cannot retire a previous standard model. No weights, user audio or transcripts travel with the binary or the source changes.

## Verification before signing

Three independent trials of each encoder gave identical scores per clip. With 76 accepted synthetic clips and 1,721 words the candidate made 121 word edits against 101 for regular Ultra. All accepted clips returned text. The extra sample beyond 90 seconds was excluded. Compact used windows for 26 turns. The app-hosted simulator bypasses real microphone capture, Neural Engine placement and extension memory limits. Collect Compact Ultra phone results under zvukey-78f7. The separate Parakeet 110M app study remains under zvukey-3sef.

On an iPhone 13 Pro Max simulator running iOS 27.0, cancelled and restarted the live GitHub download, verified the prepared weights, enabled the experiment and relaunched in Russian. Disabling and removing the encoder kept the base model. Confirmed a failed test for the standard success flag before fixing it, then passed 37 focused checks and 32 ordinary-project checks. The first full run used the interactive simulator and was interrupted after the saved Ultra switch led to an invalid test assumption and unexpected downloads. Reproduced with complete files and Compact off. See zvukey-nbkp.

Both 2,000-sentence typing replays passed with deterministic Swift hashing. Top-three counts and suggestion digests match. One of 6,002 outputs differed only in the capitalization of Anna on the first baseline, as in zvukey-2byw. No optional neural binary was installed. The 17 Python checks and all 140 Fastlane assertions passed. The generator uses the locked FluidAudio 0.18.5 Git object, two patches and a checked source fingerprint. No public GitHub branch or pull request change is needed for this TestFlight experiment.

## Release checks

Fastlane verify on a separate iPhone 13 Pro Max simulator running iOS 27.0 finished with 1,761 passes, no failures and 17 skips for optional assets, device speech, performance or replay cases. The separate typing gate ran twice. All 1,600 Russian swipe cases, three passes over 288 English review clips, Quick Fix and punctuation matched the accepted controls. Source and binary privacy audits passed.

All nine added Swift files and both updated comparison tests passed SwiftLint and SwiftFormat. Across all 22 changed Swift files, strict SwiftLint had 119 findings compared with 123 on the base. Eight inherited files still need formatting. The existing warmUp function now scores 37 for complexity instead of 31. Keep the cleanup under zvukey-l4ip and avoid changing shipped code after signing.

The first extra English trial correctly rejected a changed local test ZIP. A global ZIP export in the temporary command wrapper let the system zip tool append copies of the four app executables to that fixture during upload. Reproduced separately with dummy files. Removed the export, confirmed the same IPA SHA-256 before and after upload, discarded the redundant fixture and independently downloaded the verified 605,290,144-byte release again. The published encoder and the IPA were unchanged.

## Summary of Changes

Adapted PR #22 for ZvuKey as an opt-in TestFlight experiment. The shared app downloads and verifies the separate encoder, the keyboard can use it after Stop, and regular Ultra and Apple Speech remain available. The build adds the real recognizer label, localized setup and limits, a rollback path, an optional project configuration and regression checks. No source push or draft merge.

Fastlane build_beta and upload_beta shipped the signed 1.0.0 (12) IPA from 57b1838b888892735ceddc1bf3aaee797f66e580. The export is 57,304,388 bytes, 133,171 more than build 11. SHA-256 is 40a556881f01e4ce9b5f7c0440f8a9d2c89e903e5a4dd845e9457faa80411ef2. App, keyboard and widget signatures, provisioning, App Group membership, dSYMs, notices, resources and exclusions checked in the archive and IPA. The 18 Swift and C++ warnings during archive were in the pinned dependency.

The App Store Connect API linked the complete upload to this exact valid build with no reported errors or warnings. Verified English and Russian notes against Apple, notifications enabled, and IN_BETA_TESTING for ZvuKey Internal and ZvuKey Public Beta. The [invitation](https://testflight.apple.com/join/dpqkwrCE) served the open ZvuKey invitation page with HTTP 200 on iPhone and Mac user agents. The public limit is unchanged at 1,000.

The follow-up changed tests and documentation only. On three passes per model, each clip score repeated exactly for the 180 English sentences read by a synthetic Russian voice. Compact made 219 word edits vs 223 for regular Ultra, with 104 vs 105 exact sentences and Cyrillic on 27 vs 28 clips. Results precede any optional spelling correction. See [setup, limitations and measurements](../ios/docs/compact-ultra.md). The physical keyboard limit, startup, fallback and stability are still unverified on real phones.
