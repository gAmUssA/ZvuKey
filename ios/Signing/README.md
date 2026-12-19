# ZvuKey iOS signing

This is a fork of [Hex](https://github.com/anomalyco/hex) ([MIT](../../LICENSE),
Copyright (c) 2026 Christopher Langton).

Use a Mac with Xcode 26+, XcodeGen 2.46+ and Python 3. Sign in under
**Xcode › Settings › Accounts**. Choose your team and its ten-character
Team ID. Run the commands from the repository root.

## Automatic signing

Substitute your Team ID and a unique lowercase reverse-DNS identifier.
Use one command for the mode you want.

**Shared app and keyboard** requires a team with the App Groups capability.

```sh
python3 ios/scripts/personal-project.py --team YOURTEAMID --bundle-id net.yourdomain.jex
```

**Standalone keyboard** works without the App Groups capability, including
with a personal team.

```sh
python3 ios/scripts/personal-project.py --team YOURTEAMID --bundle-id net.yourdomain.jex --no-app-group
```

Open `ios/HEXMobile.xcodeproj`. Under **Signing & Capabilities**, verify the
team for `HEXMobile`, `HEXKeyboard` and `HEXWidgets`. Run the `HEXMobile`
scheme on your iPhone. Xcode provisions the targets and signs the build.
The script generates a project locally. It doesn't contact Apple, install
profiles or sign binaries.

| Item | Example |
| --- | --- |
| App | `net.yourdomain.jex` |
| Keyboard | `net.yourdomain.jex.keyboard` |
| Widgets | `net.yourdomain.jex.widgets` |
| Shared App Group | `group.net.yourdomain.jex` |
| Keyboard handoff scheme | `net.yourdomain.jex.dictation` |

For the shared build, the app and keyboard profiles must both include
the same App Group. If automatic signing can't register it, use the Apple
Developer portal to create the group and assign it to both App IDs.
Enable **Allow Full Access** for the installed ZvuKey keyboard.

Standalone mode uses `Signing/none.entitlements` for both targets. The
keyboard can use Apple Speech on supported devices. The app's settings,
keyboard Labs choices, Parakeet models and [remote dictation](../relay/README.md)
setup can't cross into the standalone keyboard. Use a shared build for
those features.

## Regenerating a personal project

```sh
python3 ios/scripts/personal-project.py
```

Run this after pulling upstream changes or adding optional resources. The
ignored `ios/.jex-personal/project.json` holds the Team ID, bundle ID and
sharing choice. The generator reads `ios/project.yml` through `personal.yml`
and, for shared builds, `personal-group.yml`. The generated plists and
shared entitlements stay in `ios/.jex-personal/`. The app and extension
read the prefix at runtime. Keep the tracked defaults intact.

- **Another team, prefix or sharing mode** — run the full command again
  with both values and the desired mode. Changing the prefix creates a
  different app and data container. Match the old prefix to upgrade in place.
- **Back to the stock simulator project** — run `(cd ios && xcodegen generate)`.
  This uses placeholders and leaves the personal settings available.
  Run the no-argument command above to return to your personal project.
- **Project generation fails** — check `xcodegen --version`, confirm the
  Team ID contains only uppercase letters and digits, and use lowercase
  dot-separated labels for the prefix. XcodeGen failures preserve the
  previous saved choices.

## Manual provisioning

Generate your project first. For an archive with manual signing, supply
`HEX_CODE_SIGN_STYLE=Manual`, `HEX_PROFILE_APP`, `HEX_PROFILE_KEYBOARD`
and `HEX_PROFILE_WIDGETS` to `xcodebuild`. Use profiles for the same team
and generated identifiers. The project also accepts per-target overrides
`HEX_APP_ENTITLEMENTS` and `HEX_KEYBOARD_ENTITLEMENTS`. Keep signing files
and profile names out of Git.

Run `python3 -B ios/scripts/test-personal-project.py` for the offline generator
checks. The [installation guide](../../README.md#full-installation-instructions-ios)
covers device activation and verification.
