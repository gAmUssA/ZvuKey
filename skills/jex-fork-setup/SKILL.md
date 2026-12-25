---
name: jex-fork-setup
description: Set up a personal fork of ZvuKey (the iOS keyboard fork of anomalyco/hex), wire git remotes, configure Apple Developer signing, bundle IDs, and App Groups (or no-App-Group mode), generate the Xcode project with XcodeGen, and build/install ZvuKey on an iPhone. Use when someone asks to fork ZvuKey, set up their own personal ZvuKey build, change bundle IDs or App Groups, fix iOS signing or provisioning profiles, or install ZvuKey on a device.
license: MIT
---

# ZvuKey personal fork & iOS build setup

Use this skill to take a fresh clone or fork of ZvuKey all the way to a signed build installed on an iPhone, while keeping personal signing details safe and keeping the project self-contained.

## Guardrails

- Keep Team IDs, profile names, device identifiers and private hosts out of Git. Use the local, ignored `ios/.jex-personal/` directory for project generation.
- **No model weights in Git:** `ios/NeuralLM/*.bin` is gitignored. Never commit `jex-lm.bin` (use `jex-gboard-lm` if the user wants it locally).

## Step 1: Check prerequisites

Verify the macOS build host has:

```sh
python3 --version
xcodebuild -version     # Xcode 26+
xcodegen --version      # XcodeGen 2.46.0+ (brew install xcodegen)
```

If the user is on Linux, you can edit config, docs, and scripts locally, then sync or push to a macOS host for `xcodegen` and `xcodebuild`.

## Step 2. Check the checkout

Use `git remote -v` to confirm this is the intended ZvuKey fork. A shallow
checkout of ZvuKey is sufficient. Only fetch upstream Hex when
[importing a specific iOS change](../../ios/docs/upstream.md).

## Step 3. Generate the personal project

From the repository root, substitute the owner's Team ID and unique lowercase reverse-DNS bundle ID.

```sh
python3 ios/scripts/personal-project.py --team YOURTEAMID --bundle-id net.yourdomain.zvukey
```

- For shared settings, keep the default App Group. Check that the paid team can provision `<prefix>` and `<prefix>.keyboard` with `group.<prefix>` and provision `<prefix>.widgets`.
- For a standalone keyboard, including a free personal team, add `--no-app-group`. The keyboard uses its own container and Apple Speech on supported devices. Skip shared models and remote dictation.
- The [signing guide](../../ios/Signing/README.md) describes the ignored files and how to change modes. Keep the tracked project spec, Swift constants and entitlements unchanged.

### Optional remote dictation

Skip this step for a local-only build. For shared remote dictation use an
App Group, [set up a relay](../../ios/relay/README.md) and [choose providers](../../ios/relay/providers.md)
before the final generation step. Keep provider keys and the optional work profile
on the server. The ignored `ios/HEXShared/JexDictationRelay.plist` contains
only the private HTTPS relay URL at `/v1/dictate`. Verify the plist is
ignored and present in the app and keyboard after building.

## Step 4. Regenerate after adding optional resources and build

Use the saved choices. Plain `xcodegen generate` restores the default `io.gamov.zvukey` project with no team.

```sh
python3 ios/scripts/personal-project.py
```

### Automatic signing (Xcode GUI or CLI)

Open `ios/HEXMobile.xcodeproj` in Xcode, verify your Team under **Signing & Capabilities** for `HEXMobile`, `HEXKeyboard`, and `HEXWidgets`, select your connected iPhone, and run the `HEXMobile` scheme.

Or archive from CLI:

```sh
cd ios
xcodebuild -project HEXMobile.xcodeproj \
  -scheme HEXMobile \
  -configuration Release \
  -destination 'generic/platform=iOS' \
  -archivePath build/ZvuKey.xcarchive \
  archive
```

### Manual provisioning profiles (CI / OTA builds)

Override the build settings exposed in `ios/project.yml`:

```sh
cd ios
xcodebuild -project HEXMobile.xcodeproj \
  -scheme HEXMobile \
  -configuration Release \
  -destination 'generic/platform=iOS' \
  HEX_CODE_SIGN_STYLE=Manual \
  HEX_PROFILE_APP="<app profile name>" \
  HEX_PROFILE_KEYBOARD="<keyboard profile name>" \
  HEX_PROFILE_WIDGETS="<widgets profile name>" \
  -archivePath build/ZvuKey.xcarchive \
  archive
```

## Step 5: Verify before installing

1. Branding check: `python3 ios/scripts/check-jex-name.py source ios`
2. Privacy boundary check (Release builds run this automatically as a post-build script; set `HEX_BUNDLE_ID_PREFIX` to your prefix if running manually):
   `HEX_BUNDLE_ID_PREFIX=net.yourdomain.zvukey ./ios/scripts/audit-ios-privacy.sh --source-only`
3. Simulator unit tests:
   `xcodebuild test -project ios/HEXMobile.xcodeproj -scheme HEXMobile -destination "id=<SIM_UDID>"`

## Step 6: On-device activation

1. Launch **ZvuKey** once on the iPhone and finish onboarding (microphone access + speech model download).
2. Enable **Settings › General › Keyboard › Keyboards › Add New Keyboard… › ZvuKey**.
3. Open **ZvuKey** in that list and toggle **Allow Full Access** on.
4. Confirm the Passwords chip on a login field, space-bar horizontal + vertical cursor movement, and voice dictation.
5. For a relay build, open **Settings → Labs → Dictation → Provider**, choose an entry and enable **Remote dictation** or **Astra dictation**. Check the cloud icon and diagnostics, then turn it off to verify local speech. Changing providers requires a fresh opt-in.
