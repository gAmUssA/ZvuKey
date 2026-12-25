---
# zvukey-mu4u
title: Try Compact Ultra on physical iPhones through TestFlight
status: in-progress
type: feature
priority: high
created_at: 2026-12-24T23:55:59Z
updated_at: 2026-12-25T00:52:58Z
---

Test the encoder and inline path proposed in draft #22 at 08a6f420 in a private release build. Keep the public PR open pending device measurements. See zvukey-rohv for the control.

- [x] Verify the release baseline, model provenance and packaging.
- [x] Stage the tested FluidAudio patches for project generation and Fastlane.
- [x] Implement an optional verified install and explicit opt-in with safe fallback.
- [x] Explain support, trade-offs and the actual engine in the app and test notes.
- [ ] Exercise real model inference, regression checks, simulator UI and signed archive.
- [ ] Deliver to TestFlight and confirm processing, notes, groups and public availability.

## Trial scope

[ADR 0010](../docs/adr/0010-optional-compact-ultra-trial.md) records the build switch, App Group contract and rollback. The app verifies and compiles the optional encoder and writes the versioned completion receipt. The keyboard reads only that completed generation after explicit opt-in. Its existing result consumer shows the recognizer that produced the text. Trial loads have their own interruption counter and cannot retire a previous standard model. No weights, user audio or transcripts travel with the binary or the source changes.

## Verification before signing

Three independent trials of each encoder gave identical scores per clip. With 76 accepted synthetic clips and 1,721 words the candidate made 121 word edits against 101 for regular Ultra. All accepted clips returned text. The extra sample beyond 90 seconds was excluded. Compact used windows for 26 turns. The app-hosted simulator bypasses real microphone capture, Neural Engine placement and extension memory limits. Continue measuring phones under zvukey-3sef.

On an iPhone 13 Pro Max simulator running iOS 27.0, cancelled and restarted the live GitHub download, verified the prepared weights, enabled the experiment and relaunched in Russian. Disabling and removing the encoder kept the base model. Confirmed a failed test for the standard success flag before fixing it, then passed 37 focused checks and 32 ordinary-project checks. The first full run used the interactive simulator and was interrupted after the saved Ultra switch led to an invalid test assumption and unexpected downloads. Reproduced with complete files and Compact off. See zvukey-nbkp.

Both 2,000-sentence typing replays passed with deterministic Swift hashing. Top-three counts and suggestion digests match. One of 6,002 outputs differed only in the capitalization of Anna on the first baseline, as in zvukey-2byw. No optional neural binary was installed. The 17 Python checks and all 140 Fastlane assertions passed. The generator uses the locked FluidAudio 0.18.5 Git object, two patches and a checked source fingerprint. No public GitHub branch or pull request change is needed for this TestFlight experiment.
