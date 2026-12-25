---
# zvukey-ixb6
title: Keep the Quick Fix practice field visible with ZvuKey open
status: completed
type: bug
priority: normal
created_at: 2026-12-22T00:39:08Z
updated_at: 2026-12-25T16:49:58Z
parent: zvukey-nfny
---

The actual keyboard is taller than the Apple keyboard. Switching to ZvuKey covered part of the practice text. Installing the pack while editing pushed the field and some examples below the keyboard. Fix this before build 6 goes to testers.

- [x] Keep the practice field above the keyboard and all examples reachable while the number of rows changes.
- [x] Check spelling and both pack examples, Apply and Undo, with the actual keyboard and Full Access off.
- [x] Add a regression check and verify the iOS release target.

The layout test reproduced 19 and 84 points of overlap at two heights before the change. It passed after moving the practice field to a bottom safe area inset and adding a keyboard dismissal control. All 29 targeted public tests and 40 tests on the release configuration passed.

On an iPhone 17 simulator with the real extension installed and Full Access off, the editor stayed above the keyboard for малако, Она пришел домой., Дети играет в парке. and Я купил красивая машина. The UI downloaded the GitHub pack over Wi-Fi between the second and third examples. Each preview left the field intact, Apply produced the expected correction, Undo restored the input and the dismiss control preserved the last sentence.

The public iPhone Release build passed without compiler warnings, along with source and bundle privacy checks. The separate UI test completed without failures after installing the optional pack from the public URL.

## Summary of Changes

The practice editor now occupies the bottom safe area while the sample list scrolls. A keyboard dismissal button preserves the current text. Added a layout regression test for changing keyboard heights and updated the settings and testing guides. The release target, 29 focused simulator tests, 40 release-configuration checks, strict SwiftLint and the installed-keyboard exercise passed. Real iPhone memory and layout checks remain with TestFlight.
