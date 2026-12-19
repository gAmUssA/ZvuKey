# ZvuKey TestFlight builds

Use one public `HEXMobile` scheme for the app, keyboard and widgets.
GigaAM Dev and Multilingual v2 are optional downloads in that same app.
A tester can install Dev alone. Neither model belongs in the archive.

## Local checks

Use a Mac with Xcode 26+, an iPhone simulator, XcodeGen 2.46+, Python 3
and a separate [Ruby and Bundler installation](https://docs.fastlane.tools/getting-started/ios/setup/).
The workflow has been exercised with Xcode 27.2, Ruby 4.0.10 and Bundler 4.1.0.
For Homebrew Ruby, put `$(brew --prefix ruby)/bin` first on `PATH`.

Run from the repository root, then stay in `ios/` for the rest of this guide.
Use a clean checkout with no personal settings for the simplest rehearsal.
The simulator and archive need network access on the first run for the pinned
Swift dependencies. The following steps need no Apple account.

```sh
cd ios
bundle config set --local path vendor/bundle
bundle install
bundle exec ruby fastlane/zvukey_test.rb
xcrun simctl list devices available
export SIM_UDID='<your iPhone simulator UUID>'
bundle exec fastlane ios verify
bundle exec fastlane ios archive_unsigned version:1.0.0 build:1
```

- `verify` regenerates the project, checks the public sources and privacy
  manifests, and runs the iPhone suite with deterministic hashing. Some
  tests require optional assets. Look for the pass and skip counts, log
  and `.xcresult` path in the output.
- `archive_unsigned` builds for a generic iPhone in Release with code signing
  disabled. It checks all three bundle IDs, extension types, version, build,
  keyboard URL, branding, privacy and absence of private resources. Inspect
  `build/testflight/unsigned/ZvuKey-1.0.0-1.xcarchive` locally. Installing
  or uploading requires a separate signed build.
- Both archive lanes reject a personal relay plist, local feedback override
  or private typing model. Leave these in the personal checkout and build
  the beta in a clean one. A saved personal project must use the shared
  ZvuKey identity below for either archive lane. The simulator suite can
  use other personal identifiers.

Supply a three-part numeric version and a positive integer build to the
archive and delivery commands. They override the project defaults for that
build only. Move a prior artifact aside to repeat the same version and build.
Use a new build number for each upload.

### Exercise GigaAM Dev alone

Check for the Russian Milena system voice with `say -v '?'`. With the same
`SIM_UDID`, run the optional download check.

```sh
bundle exec fastlane ios gigaam_dev
```

The lane synthesizes a Russian sentence with GitHub and Docker to a file,
downloads and verifies Dev (255 MB) through the app installer in an empty
test directory, and sends Stop through the keyboard bridge. It checks that
the local decoder delivers one result, removes the recording and keeps
Multilingual absent. The check requires one pass and zero skips. It uses a
simulated microphone and plays no sound. See [both-model tests](build-and-test.md#check-gigaam-with-synthetic-speech)
to compare the recognizers.

## Signing later

The ZvuKey team has registered the three bundle IDs and the App Group below.
The handoff scheme is local to the app. For a separate fork, follow
[personal signing](../Signing/README.md) with your own prefix. It creates
a separate installation and data container.

| Item | Identifier |
| --- | --- |
| App | `io.gamov.zvukey` |
| Keyboard | `io.gamov.zvukey.keyboard` |
| Widgets | `io.gamov.zvukey.widgets` |
| App Group for app and keyboard | `group.io.gamov.zvukey` |
| Handoff scheme | `io.gamov.zvukey.dictation` |

1. Open the existing **ZvuKey** iOS app in App Store Connect. Its bundle ID
   and SKU are both `io.gamov.zvukey`. TestFlight builds go to this one
   record. The keyboard and widgets ship with the app. Only the app and
   keyboard share the App Group.
2. Generate the shared project with your actual Team ID. Keep the ignored
   `.jex-personal/` directory private.

   ```sh
   python3 scripts/personal-project.py --team YOURTEAMID --bundle-id io.gamov.zvukey
   ```

3. Open `HEXMobile.xcodeproj` and check Signing & Capabilities for all three
   targets. Use Xcode to prepare the development and App Store distribution
   signing identities and profiles first. The lanes omit `-allowProvisioningUpdates`
   and cannot register identifiers or repair missing profiles for you.
4. Run `bundle exec fastlane ios build_beta version:1.0.0 build:1`.
   This signs a new archive and exports it locally using
   [ExportOptions.plist](../fastlane/ExportOptions.plist). Check for
   `build/testflight/signed/ZvuKey-1.0.0-1.ipa`. The export must have valid
   signatures, matching team and application identifiers, the app's
   [beta entitlement](https://developer.apple.com/library/archive/qa/qa1830/_index.html)
   and the shared App Group. Keep the archive for symbolication.

## Upload later

Only `upload_beta` calls [Fastlane's TestFlight uploader](https://docs.fastlane.tools/actions/upload_to_testflight/).
Set `ZVUKEY_ASC_KEY_JSON` to the absolute path of a private
[Fastlane API key JSON](https://docs.fastlane.tools/app-store-connect-api/#using-fastlane-api-key-json-file)
outside the repository. Keep the private key and JSON out of Git and logs.
Check [automatic tester access](https://developer.apple.com/help/app-store-connect/test-a-beta-version/add-internal-testers/)
in App Store Connect before sending a build.

```sh
bundle exec fastlane ios upload_beta version:1.0.0 build:1
```

The command rechecks the named signed IPA, uploads it and returns before
processing finishes. It requests no tester distribution or beta review.
Confirm [processing](https://developer.apple.com/help/app-store-connect/manage-builds/upload-builds/)
and the exact version and build in App Store Connect before assigning testers.
The upstream [Hex release scripts](releasing.md) belong to a separate team.

## Check on an iPhone

Install the processed build. Allow Full Access for the ZvuKey keyboard and
grant microphone access to the app. Keep remote dictation off. In **Dictation
→ Russian and English**, download only **GigaAM Dev** and tap **Use**.
Switch to airplane mode. In Notes, try English, ЙЦУКЕН and both phonetic
layouts. Enable the landscape split, dictate a short Russian sentence, and
check for a responsive meter and one insertion on Stop. Cancel a second
recording and confirm nothing is inserted. Repeat after opening the host
app from a cold keyboard and returning to Notes. Check that the microphone
stops when the session ends. Repeat with Multilingual if comparing accuracy.
