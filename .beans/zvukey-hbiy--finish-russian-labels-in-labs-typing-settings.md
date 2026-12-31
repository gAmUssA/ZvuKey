---
# zvukey-hbiy
title: Finish Russian labels in Labs typing settings
status: todo
type: bug
priority: low
created_at: 2026-12-30T04:43:18Z
updated_at: 2026-12-31T21:15:26Z
parent: zvukey-qrur
---

In a Russian launch of the iPhone 17 simulator, open Settings → Эксперименты → Ввод текста. The two Delete controls use Russian. Six other rows on the same card still show English titles and explanations. Reproduce with the settings-experiments-end debug scene and ru_RU. Found while checking zvukey-x96y.

- [ ] Translate Learn where I tap, Two-thumb selection, Steadier key haptics, Pull down to undo autocorrect, Emoji shortcodes and Don't suggest words. Check their explanatory text and any controls revealed after enabling them.
- [ ] Check Russian labels and VoiceOver in the compiled app, including a large text size. Preserve independent toggles and current settings when switching languages.
