---
# zvukey-snti
title: Review GigaAM Dev findings from an iPhone 13 Pro Max
status: completed
type: task
priority: normal
created_at: 2026-12-31T14:59:24Z
updated_at: 2026-12-31T15:25:35Z
parent: zvukey-xm4d
---

Review [PR #48](https://github.com/gAmUssA/ZvuKey/pull/48) on its submitted commit. Separate phone observations from later prototype tests. Keep settings, model files and the keyboard runtime unchanged.

- [x] Check the proposed document and pinned references against the reported data and ZvuKey’s GigaAM Dev code.
- [x] Verify the exact PR head locally, including the GigaAM keyboard tests and the checks for the reference document.
- [x] Preserve the original commit and reference in the ZvuKey integration branch. Record the test findings and keep hardware checks open in zvukey-1un4.

## Reviewed sources

The only file in the PR is the [GigaAM keyboard reference](../ios/docs/gigaam-keyboard-reference.md). All six links resolve. Checked the early [five-second implementation](https://github.com/shelajev/ZvuKey/commit/4d549a76c) separately from the [later prototype](https://github.com/shelajev/ZvuKey/commit/9e5dcfa5e6371de2e823d68eac43a74718e3ceb5). The three successful turns and one failure are the contributor’s observations. There is no raw device trace or matched before-and-after recording in the PR.

ZvuKey rechecks the full 255,076,352-byte file and creates a fresh decoder per turn. A cache hit and reuse of a live decoder are separate operations. The prototype’s 50 MiB window and 44 MiB retention thresholds are experiments. The prototype predates ZvuKey’s fan check and can return text with gaps. Keep our speech check and complete-result policy.

## Verification

The full HEXMobile suite ran with the pinned Dev and Multilingual models on an iPhone 13 Pro Max simulator with iOS 27.0. On `3d6b633d78440a21489ed602653f23811f29c192`, 1,897 tests passed and 42 conditional tests skipped. All 61 GigaAM, speech detection, diagnostics and interrupted-load checks passed. Branding, source privacy, secret scanning, links, Beans and 13 Fastlane tests passed.

Ran the 13 original KeyboardGigaAMTests on the pinned fork in two configurations. All passed in the standard build. The Dev-only build passed 12. Its inherited routing assertion at line 42 expects a Multilingual handoff after the test selects that model. The profile deliberately forces Dev and returns no handoff. A separate check confirmed the override. That branch of the fork is outside the PR.

The opt-in `DictationComparisonTests/compareSyntheticSpeech()` replayed the same 48 short clips once and six Russian length cases three times per decoder. Both made 31 word edits across 289 short-clip words. In all three length runs, ZvuKey made one edit and CopeyKey made four across 585 words. Every error in that set was in the same 59-second dense clip. The other five cases matched, including all 234 words of the 121-second paused recording.

## Summary of Changes

Preserved the contributor’s commit and document intact. Added the [paired comparison](../ios/benchmark/dictation/older-iphones.md#gigaam-dev-in-the-keyboard) and the remaining hardware checks to zvukey-1un4. The release record is the ZvuKey integration PR, since the repository has no hosted checks and local verification applies to same-repository PRs.

Seven extra simulator checks on the pinned fork covered file identity, repair, same-size corruption, removal, symlinks, decoder reuse, memory pressure, the profile override, synthetic fan noise and 126 frame-coverage cases. The median paired saving was 92 ms for reusing verification, versus 6.5 ms for retaining an already verified decoder in a separate test. The fork produced text from fan noise that ZvuKey rejected. These measurements apply to the simulator’s test process. No changes to the app, keyboard, downloads, signing or CI.
