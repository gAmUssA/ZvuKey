---
# zvukey-5ozx
title: Deliver ZvuKey build 4 and update tester guidance
status: completed
type: task
priority: normal
created_at: 2026-12-20T20:50:45Z
updated_at: 2026-12-25T16:49:52Z
parent: zvukey-q5ly
---

Use the configured Fastlane App Store Connect key. Verify the exact release, internal and external groups, bilingual testing notes and the website. Leave App Store publication separate.

- [x] Check Apple access, available build number, content and signing configuration.
- [x] Verify the beta candidate and both sets of release notes.
- [x] Upload once, verify processing, groups and notes.
- [x] Publish and verify the bilingual site with matching features.

Fastlane JSON key verified for io.gamov.zvukey with 1.0.0 builds 1–3. User selected experimental in-keyboard GigaAM Dev for this candidate. Rebuild and verify with the new code from zvukey-hdeb before any upload.

Before signing, the new Dev path is included in the private synthetic handoff test. A dry merge resolved the language-switching documentation alongside the new keyboard instructions. Both application graphs pass the source privacy gate in a configuration fixture. The local Fastlane tests pass 10 tests and 124 assertions. New TestFlight notes are ready in English and Russian. Both groups and the existing invitation were verified read-only. A local API fixture checks metadata, notification settings, group assignment and retries. The bilingual site commit passed 29 tests, 2,040 layout checks, 16 invitation QR decodes and 36 accessibility checks. Hold publication until the new build is available. The Mac updated Xcode during the simulator run and needs local component authorization before the final run and archive.

ZvuKey PR #10 merged at 631853b4. After component installation, Xcode 27.3 built both architectures. Integrated the experiment into the private release branch with the existing icon. The local 1.0.0 (4) suite passed 1,563 tests with 18 optional skips and no failures, including fresh Dev-only installation, handoff, in-keyboard recognition and removal. All 25 research tests passed. The full keyboard in a second simulator app inserted one result with the host closed and kept the field unchanged on cancel. Checked the Russian toggle, opt-out and low memory. Both signed archive and exported IPA passed privacy, package, signature, entitlement and first-party dSYM checks. No weights or audio shipped. Prepared English and Russian What to Test and checked the in-app notes. Physical microphone and device memory remain field tests.

Fastlane uploaded 1.0.0 (4) once with the configured API key. Apple marked processing complete with no reported errors. Apple rejected the checkmark symbol in the first notes request, so both languages name the controls in words. Both saved strings match the local copies. After assignment to the two existing groups and one Beta App Review submission, two independent reads showed IN_BETA_TESTING internally and externally with automatic notifications enabled. The public invitation still presents the ZvuKey join button and retains the 1,000-person cap. No App Store submission.

## Summary of Changes

Released ZvuKey 1.0.0 (4) through the Fastlane API key to the existing internal tester and public group. Saved matching English and Russian What to Test notes. Added the in-app What’s New entry, Cyrillic phonetic fixes, independent placement settings, selected Hex updates and opt-in GigaAM Dev in the keyboard on iOS 26 and later. The default remains unchanged. Keep checking microphone access, memory and substitutions such as «логи» becoming «логин» on physical iPhones.

The app change merged in [PR 10](https://github.com/gAmUssA/ZvuKey/pull/10) at 631853b4. The fork had no hosted push workflow. The public suite passed 1,561 tests and the private release suite passed 1,563, each with 18 optional skips. The signed archive and symbols stayed local. Updated the guide for build 5, including the API, Metal toolchain and tester note checks. All seven shell examples passed Bash and Zsh syntax checks.

Both [English](https://gamov.io/zvukey/) and [Russian](https://gamov.io/zvukey/ru/) pages shipped in [PR 91](https://github.com/gAmUssA/gamussa.github.com/pull/91) at 0f87f62 after Apple confirmed testing. [Pages run 50689562487](https://github.com/gAmUssA/gamussa.github.com/actions/runs/50689562487) passed. Both pages, the project entry and eight assets matched the tested files. Live browser checks covered all five layouts, 2,040 size and layout combinations, 36 automated accessibility scans, 16 QR scans and eight interaction runs. The public link and 1,000-person limit remain unchanged.
