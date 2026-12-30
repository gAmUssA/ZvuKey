---
# zvukey-z2z2
title: Translate the build 18 Delete slider and startup labels into Simplified Chinese
status: todo
type: bug
priority: low
created_at: 2026-12-30T08:12:28Z
updated_at: 2026-12-30T08:12:28Z
parent: zvukey-5s4n
---

Comparing ios/HEXMobile/Localizable.xcstrings at build 17 and 18 showed 59 changed strings with Russian translations. Seven have no zh-Hans entry. Their English source strings are the fallback.

- [ ] Translate the short recording title and detail, the slider title, its release note and Labs explanation, Release to cancel and Delete previous word.
- [ ] Check the compiled strings in the app and keyboard, the VoiceOver action and the Labs row with large type. Keep the English and Russian values intact.
