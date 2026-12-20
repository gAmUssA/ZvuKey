---
# zvukey-5ozx
title: Deliver ZvuKey build 4 and update tester guidance
status: in-progress
type: task
priority: normal
created_at: 2026-12-20T20:50:45Z
updated_at: 2026-12-20T21:54:37Z
---

Use the configured Fastlane App Store Connect key. Verify the exact release, internal and external groups, bilingual testing notes and the website. Leave App Store publication separate.

- [x] Check Apple access, available build number, content and signing configuration.
- [ ] Verify the beta candidate and both sets of release notes.
- [ ] Upload once, verify processing, groups and notes.
- [ ] Publish and verify the bilingual site with matching features.

Fastlane JSON key verified for io.gamov.zvukey with 1.0.0 builds 1–3. User selected experimental in-keyboard GigaAM Dev for this candidate. Rebuild and verify with the new code from zvukey-hdeb before any upload.

Before signing, the new Dev path is included in the private synthetic handoff test. A dry merge resolved the language-switching documentation alongside the new keyboard instructions. Both application graphs pass the source privacy gate in a configuration fixture. The local Fastlane tests pass 10 tests and 124 assertions. New TestFlight notes are ready in English and Russian. Both groups and the existing invitation were verified read-only. A local API fixture checks metadata, notification settings, group assignment and retries. The bilingual site commit passed 29 tests, 2,040 layout checks, 16 invitation QR decodes and 36 accessibility checks. Hold publication until the new build is available. The Mac updated Xcode during the simulator run and needs local component authorization before the final run and archive.
