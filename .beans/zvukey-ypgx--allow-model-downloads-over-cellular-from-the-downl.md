---
# zvukey-ypgx
title: Allow model downloads over cellular from the download screen
status: completed
type: bug
priority: normal
created_at: 2027-01-01T17:55:37Z
updated_at: 2027-01-01T18:26:34Z
parent: zvukey-4jsr
---

The user reports that model downloads only work on Wi-Fi and wants a way to opt into cellular data. Keep Wi-Fi as the default for large transfers and respect existing choices.

- [x] Trace download entry points and actual request policies. Identify gaps in consent, visibility or enforcement.
- [x] Make the choice easy to find when downloading and ensure retry uses the selected policy.
- [x] Test both choices and verify the result in the app. Document the remaining physical network checks.

## Summary of Changes

Home now offers a separate **Use mobile data** button beside the waiting Parakeet download. Dictation shows the same choice and size near the top. The keyboard notice mentions both networks. Enabling the keyboard model alone no longer gives permission to use cellular data. The existing App Group choice lasts for that download, including retries. Changing models, removing the English download or finishing clears it. GigaAM explains the network choices before the download dialog. Optional packs give a phone settings hint if cellular access is still blocked.

Before the fix, the Home card had no mobile action. A regression test left Ultra waiting at 800 bytes after Wi-Fi returned or permission changed mid-pause. Both cases now resume at byte 800. The simulated cellular journey used a local test server. The server saw no request before the tap, received the chosen English or multilingual request after it, and received no request when the switch alone was enabled. Switching away from an active English download offered a fresh choice for Ultra and again when switching back. English, Russian and Simplified Chinese were checked in the simulator, including the Russian button on iPhone SE.

A physical iPhone with Wi-Fi off is still needed for [carrier and system permission checks](../ios/docs/build-and-test.md#check-mobile-data-for-model-downloads). No actual cellular traffic or private recordings were used.
