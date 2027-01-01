---
# zvukey-x1sh
title: Keep ZvuKey split and Backspace aligned on the open iPhone Duo
status: completed
type: bug
priority: high
created_at: 2027-01-01T03:13:04Z
updated_at: 2027-01-01T03:52:49Z
parent: zvukey-qrur
---

The user reports that the keyboard occasionally stays joined on an open, wide iPhone Duo despite selecting the split layout. Each separate Backspace tap then types one m. Only synthetic text is needed to test.

- [x] Trace the wide posture decision and compare the drawn and live Backspace targets through resizing and rotation.
- [x] Fix confirmed stale geometry or touch behavior without changing intentional joined, narrow or keypad layouts.
- [x] Check the real Duo simulator and regression suite. Describe any physical phone checks that remain.

## Per-tap reproduction

- [x] Reproduce three independent taps while the keyboard still has the previous width. Check both joined and split key positions.
- [x] Verify independent taps, a deliberate m and a hold in the installed extension in a separate simulator app.

## Summary of Changes

At a keyboard width of 801 pt the centre of Backspace lands in the 951 pt layout’s m target. With an outstanding layout pass, three separate test taps changed abcdef to abcdefmmm on both joined and split rows. A second test resized the enclosing UIInputView first and reproduced abcm in place of ab. A stale compact height could also keep wide rows joined.

The keyboard now settles a mismatched host or key width before hit testing. It chooses the inner rows from available space, respects the joined preference, and drops pending touches and delete repeats when the keys move. A redraw at the same size preserves a normal press. The globe keeps its conservative route if the screen or keyboard is wide.

The 43 focused tests passed on the Duo simulator, including the 13 transition tests. In a separate simulator app using the installed extension, four fresh taps deleted exactly four characters with either setting. A deliberate m, repeat, release and another m all worked. Folding, reopening and rotating retained the test text and restored the split. A physical Duo check remains on the build 22 milestone. These controlled reproductions do not establish the precise timing on the reporter’s phone.
