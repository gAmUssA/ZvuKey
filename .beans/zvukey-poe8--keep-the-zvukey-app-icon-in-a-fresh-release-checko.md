---
# zvukey-poe8
title: Keep the ZvuKey app icon in a fresh release checkout
status: completed
type: task
priority: normal
created_at: 2026-12-23T02:14:29Z
updated_at: 2026-12-25T16:50:07Z
parent: zvukey-ge22
---

The unsigned app built from PR #16 uses the original Hex app icon. The release checkout has the newer ZvuKey waveform artwork as local edits, so a fresh checkout may lose it. The keyboard waveform button is separate and already uses the requested design.

- [x] Confirm which source artwork should travel with the public app and retain the private release setup.
- [x] Verify the exported iPhone icon on a fresh unsigned build. Keep compiled icons out of Git.
- [x] Verify the exported icon on the next signed build.

## Contract and verification

The supplied Icon Composer source feeds Xcode's icon compiler, iOS and the existing private signing workflow. Keep resource paths, identifiers, signing configuration and keyboard controls unchanged. Check xcodebuild build -scheme HEXMobile -configuration Release -destination generic/platform=iOS CODE_SIGNING_ALLOWED=NO and compare the exported icon with signed build 9.

## Unsigned verification

The release app, keyboard and widget built for a generic iPhone as 1.0.0 (10) without signing. Branding and binary privacy checks passed. The 120×120 iPhone icon from the built app exactly matched the decoded image from signed build 9. The new commit includes only the source artwork and its Icon Composer description.

## Summary of Changes

The exported iPhone icon in the signed build 10 IPA matched the unsigned app and signed build 9. After decoding the 120×120 PNGs, all three files were identical. A fresh checkout contains the same two Icon Composer source files as the signing checkout. The keyboard waveform button is unchanged.
