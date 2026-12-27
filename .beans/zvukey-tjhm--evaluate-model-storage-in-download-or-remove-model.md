---
# zvukey-tjhm
title: Evaluate model storage in Download or remove models
status: completed
type: task
priority: normal
created_at: 2026-12-27T04:04:55Z
updated_at: 2026-12-27T04:17:19Z
parent: zvukey-x0ts
---

Decide whether a Nibware-inspired storage summary would help people managing downloaded models on older iPhones. Explore the idea for build 16 without changing the shipping app.

- [x] Map installed files, reuse, separate keyboard assets and the current management screens.
- [x] Check size reporting against the pinned packs and synthetic duplicate, unavailable and partial installs.
- [x] Compare a bilingual storage preview with the existing screen and record the recommendation and limits.

## What belongs here

The Nibware MCP lists [Storage Usage](https://nibware.dev/components/file-storage) as a Pro component with a segmented bar and legend. Use the idea with ZvuKey's own controls. No catalog source or assets are needed.

At `38b0ee92`, Dictation → Russian and English and Change model → Download or remove models open the same [screen](../ios/HEXMobile/GigaAM/GigaAMSettingsPage.swift). Restrict its summary to the five payloads it manages. App speech files and the [optional keyboard copy](../ios/HEXShared/GigaAM/GigaAMFiles.swift) have different destinations. Quick Fix and dictation review use [shared Russian packs](../ios/HEXShared/QuickFix/RussianModelPack.swift). Parakeet, Compact Ultra, Apple-managed speech assets and typing downloads belong to other screens.

## File evidence

Checked all 14 local artifacts against the project's byte lengths and SHA-256 pins with Python 3.12+ under uv. These are payload sizes of prepared examples, independent of any tester’s phone. The totals exclude install receipts and temporary files.

| Payload | Download | Installed file bytes |
| --- | ---: | ---: |
| GigaAM Dev in the app | 255,076,352 | 255,076,352 |
| Keyboard copy of Dev | local copy | 255,076,352 |
| Multilingual v2 | 827,548,800 | 827,548,800 |
| Russian grammar | 102,449,662 | 160,094,233 |
| Russian punctuation | 30,340,340 | 31,083,725 |

With Dev, grammar and punctuation, the files total 446,254,310 bytes. The keyboard copy brings that to 701,330,662. Adding Multilingual v2 brings it to 1,528,879,462. Sum bytes first, then format once in decimal units.

A Foundation probe compiled with Swift 6 and warnings as errors. SwiftLint passed. Nine synthetic checks covered empty, repeated paths, hard links, an independent copy, removal with staging present, no shared container, a partial install, a symbolic link and a file that disappeared. A copy of a 1,000,003-byte payload reported 1,003,520 allocated bytes and possible shared content. These are macOS filesystem observations.

Use [fileSize](https://developer.apple.com/documentation/foundation/urlresourcevalues/filesize) for the installed payload and compare [file identities](https://developer.apple.com/documentation/foundation/urlresourcevalues/fileresourceidentifier) within each snapshot. A second copy may [share disk blocks](https://developer.apple.com/documentation/foundation/urlresourcevalues/maysharefilecontent). Avoid "free up" promises. Deduplicating by checksum or file name would lose separate files, including each pack's different `pieces.dat`.

## Summary of Changes

Recommend a small, read-only **Model files** card for build 16. Place it below the current model status on Russian and English. A collapsed line with the total and a segmented bar opens a text breakdown. Keep installation, cancellation, selection and removal in their existing controls. Leave room for the active transfer and error messages.

- Count the two GigaAM models, the separate keyboard copy of Dev, grammar and punctuation when present. Verify file identity and expected length within known destinations. Never infer a copy from the switch or assume the selected model is the only one installed. Reuse each pack's install receipt. Leave full integrity checks to the installer.
- Read metadata off the main thread only while the app page is visible. Refresh on foreground, completed changes and removals. Discard outdated results. Avoid scanning the shared container, reading user content, opening models, requesting disk capacity, persisting totals or adding work to the extension.
- During a transfer, keep the last complete information labeled until verification. Exclude staging, report a subtotal for an identifiable incomplete pack, and label an unavailable total explicitly. Skip an empty bar. Removing the keyboard copy must leave the app copy usable. The existing app removal path also removes the keyboard copy.
- Use localized text values alongside the colors. Keep the collapsed header accessible, make each size readable with VoiceOver and stack rows for larger type. Format sizes consistently with the existing controls.

Built an offline, bilingual HTML study with five sample installations. The interactive example opens expanded to expose the comparison. The app should start collapsed to keep the controls near the top. A macOS WebKit harness exercised both languages, all five samples, the copy switch, disclosure state, totals, and page width at 320, 375, 390, 430, 744, 768, 820, 1024 and 1160 CSS pixels and font sizes of 16, 24 and 32 pixels. Fixed an overflow at larger text sizes and reran all 270 combinations. The preview uses the release's file lengths and no installed personal content.

No production source or defaults changed. This is a recommendation. Before shipping, verify actual installs, cancellations, shared file access, stale refreshes and removal on an older supported iPhone, plus native Dynamic Type and VoiceOver. In particular, check that the user can tell which file turning off Dev in the keyboard removes.
