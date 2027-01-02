---
# zvukey-hjnx
title: TestFlight build 25 — Feedback and device checks
status: draft
type: milestone
created_at: 2027-01-02T14:47:38Z
updated_at: 2027-01-02T14:47:38Z
---

Use feedback from [build 24](../ios/docs/testflight.md#what-to-test-in-build-24) to choose the next beta. Build 25 is provisional. Keep App Store submission separate (zvukey-o3yw).

## Device checks

- [ ] Check the [Dictation menu](../ios/docs/build-and-test.md#check-the-dictation-menu) after updating from build 23. Keep each keyboard-only selection while changing the app model. Check the French Parakeet controls with GigaAM saved, storage totals, large text and vocabulary import and Undo (zvukey-po7o).
- [ ] On an iPhone, [test dictation](../ios/docs/build-and-test.md#check-in-app-dictation-results) in Russian and English. Listen through headphones and the speaker. Check Play, Pause, Record again and closing the app during recognition. Compare the result and original words, then confirm Home Stats has no replay and clears with the text (zvukey-depe).
- [ ] With a suitable data plan, [test mobile downloads](../ios/docs/build-and-test.md#check-mobile-data-for-model-downloads) on a carrier network. Verify one-time consent, the saved switch after relaunch, Wi-Fi only, iOS restrictions and Parakeet resuming without extra downloads (zvukey-ypgx).
- [ ] Try the [symbol shortcuts](../ios/docs/testflight.md#what-to-test-in-build-22) in the lesson and in another app. Verify the saved hint side, hidden English hints, hold and flick, Number row, Russian variants, Транслит and spoken VoiceOver (zvukey-cfe4).
- [ ] On a physical iPhone Duo, [fold, reopen and rotate while typing](../ios/docs/build-and-test.md#check-backspace-on-iphone-duo). Verify the split returns and Backspace taps and holds never type m. Compare both choices of One keyboard when unfolded and the Delete slider (zvukey-x1sh).
- [ ] In **Dictation → Models and downloads**, check the progress and cancellation of a new model on Wi-Fi. Try an interrupted connection and retry. Verify the mobile-data choice without enabling it unintentionally. Check the reading in English and Russian with VoiceOver.
- [ ] Install over build 24 on an iPhone. Include upgrades from builds 17–23. Verify existing keyboard layouts, saved models, diagnostics consent and the app model. Try Fix Layout, Undo, Russian autocorrect and Quick Fix in another app.
- [ ] Use build 20’s [GigaAM Dev test](../ios/docs/testflight.md#compare-gigaam-dev-recordings-in-build-20) in a separate text app on an older iPhone (zvukey-1un4). Record Full or Reused, verification, loading, recognition, Stop to result, memory warnings, restarts and heat. Check repair and cancellation. Leave out recordings and private messages.
- [ ] Compare Rumble 2 Flash and GigaAM Dev on a lower-memory iPhone (zvukey-1un4). Check English spoken with a Russian accent, a fan alone, quiet speech, eight seconds and longer clips. Confirm Apple fallback in the same language, without truncation. Check app switching, the compact bar, offline recognition, keyboard restarts and heat. Keep both experiments optional.
- [ ] With TinyASR Lite on an older iPhone, test Russian, English and Ukrainian separately in Notes. Check cold and warm runs, long and short recordings, cancellation and interruptions. Test switching to Rumble and back without deleting a pack.
- [ ] With spoken VoiceOver, check Model files, keyboard copy removal, English and Russian keys on both halves, including ё and ъ (zvukey-uzw7). On the compact bar verify that only visible controls receive focus and audio starts the recording timer.
- [ ] Compare guided dictation runs only when the recognizer, location and fallback reason match. Record time after Stop and memory warnings. Track Compact Ultra (zvukey-78f7) separately from smaller app models (zvukey-3sef). Omit recordings and private text from reports.
- [ ] On full and split keyboards try the optional Delete slider. Check preview, reversal, changing fields and ordinary deletion with the switch off.
- [ ] Choose the candidate, run release checks, verify the exact processed build, both translations and both TestFlight groups.
