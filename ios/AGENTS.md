# ZvuKey iOS Agent Guide

This file covers the ZvuKey iOS keyboard fork in `ios/`. Read [`PRINCIPLES.md`](../PRINCIPLES.md) alongside this guide before making changes.

## Scope & boundaries

- **ZvuKey lives in `ios/`** (plus root `README.md`, `PRINCIPLES.md`, and `skills/jex-*`). Keep build inputs inside `ios/`.
- **Canonical upstream:** `anomalyco/hex` on branch `dev` (there is no upstream `main`). Use the [iOS import guide](docs/upstream.md) to bring in individual changes.
- **No weights or secrets in Git:** `ios/NeuralLM/*.bin` is gitignored. Never commit `jex-lm.bin`, downloaded APKs/packs, private typing fixtures, Apple Team IDs, provisioning profiles, or personal hostnames/paths.

## TestFlight releases

Keep Fastlane, build milestones and app changes on the same history. Merge
short-lived branches into `main` before distribution. Build from the verified
`main` commit and record its SHA in the [build milestone](docs/testflight.md#plan-a-build-in-beans).

Use Fastlane with the App Store Connect API first. Before the next TestFlight
delivery, check `ZVUKEY_ASC_KEY_JSON` and run the [read-only build list](docs/testflight.md#configure-fastlane-for-testflight).
If access is missing, ask the owner to set up the API key and environment
variable locally. Ask only for confirmation when ready. Keep private keys
and JSON out of chat, logs and Git. Use a browser or Xcode upload only if
the owner chooses that fallback. After uploading, check the exact build and
its tester groups separately.

## Included skills

Load the matching skill in `skills/` before running its workflow:

- [`skills/jex-fork-setup/SKILL.md`](../skills/jex-fork-setup/SKILL.md) — Forking ZvuKey, configuring signing/bundle IDs/App Group (or no-App-Group mode), generating the Xcode project, and installing on an iPhone.
- [`skills/jex-gboard-lm/SKILL.md`](../skills/jex-gboard-lm/SKILL.md) — Pulling a signed Gboard Android APK, verifying its signature and manifest checksums, converting `en-840` to `ios/NeuralLM/jex-lm.bin`, and A/B benchmarking it.
- [`skills/jex-upstream-sync/SKILL.md`](../skills/jex-upstream-sync/SKILL.md) — Monitoring `anomalyco/hex` `dev`, merging upstream commits into a personal ZvuKey fork, resolving ZvuKey conflict hotspots, and running the verification gate.

## ZvuKey-specific map (`ios/`)

- **Remote dictation:** [personal setup](relay/README.md), [providers](relay/providers.md), `HEXShared/AstraProvider.swift`, `AstraDictation.swift`, `AstraStream.swift`, `AstraUpload.swift`, `AstraRouting.swift`, `AstraStatus.swift` and `AstraDiagnostics.swift`. Keep the endpoint plist untracked. Run `AstraProviderTests`, `AstraDictationTests`, `AstraRoutingTests`, `AstraStreamTests`, `DictationStateMachineTests` and `node --test ios/relay/*.test.mjs`. On a Mac, `node ios/relay/check-stream.mjs` verifies provider selection, both Swift streaming protocols and a long Work context request against the relay using synthetic samples. Leave the private work profile outside the repository and iOS targets. Keep pre-stop model calls exclusive to **Transcribe during pauses**. Never return a partial transcript.
- **Neural context LM:** `HEXShared/FullKeyboard/ContextLanguageModel.swift`, `HEXKeyboard/KeyboardViewController+NeuralLM.swift`, `NeuralLM/README.md`, `scripts/convert-gboard-lm.py`.
- **Gboard-style key hints:** `HEXShared/FullKeyboard/KeyboardHints.swift`, `HEXShared/FullKeyboard/KeyboardKeyPlaneView.swift`, `HEXShared/FullKeyboard/FullKeyboardPalette.swift`, `HEXMobileTests/FullKeyboardEngineTests+Hints.swift`, `HEXMobileTests/KeyboardHintRenderTests.swift`.
- **Space-bar cursor (horizontal + vertical):** `HEXShared/FullKeyboard/SpaceCursor.swift`, `HEXShared/FullKeyboard/SpaceCursorLines.swift`, `HEXShared/FullKeyboard/Engine/FullKeyboardEngine+Trackpad.swift`, `HEXMobileTests/SpaceCursor*Tests.swift`.
- **Protected-field fencing & Passwords chip:** `HEXShared/FullKeyboard/KeyboardClipboard.swift`, `HEXShared/FullKeyboard/Autocorrect/`, `HEXMobileTests/PasswordsChipTests.swift`, `HEXMobileTests/KeyboardClipboardTests.swift`.
- **Incognito, one-shot keep & pruned Labs:** `HEXShared/RetiredLabs.swift`, `HEXMobile/Settings/ExperimentsSettingsPage.swift`, `HEXMobile/Settings/KeyboardSettingsPage.swift`, `HEXMobileTests/KeyboardIncognitoTests.swift`, `HEXMobileTests/OneShotKeepTests.swift`, `HEXMobileTests/RetiredLabsTests.swift`.
- **Personal builds:** Run `python3 ios/scripts/personal-project.py` to regenerate a configured checkout. Use `python3 -B ios/scripts/test-personal-project.py` for the generator checks. Keep `ios/.jex-personal/` ignored.
- **Local Labs:** `KeyboardSpeechHints.swift` only supplies Apple Speech. Run `KeyboardSpeechHintTests` and `DeleteRetargetTests` when changing the speech or gesture rules.
- **Signing & project spec:** `project.yml`, `Signing/README.md`, `Signing/none.entitlements`, `HEXMobile/HEXMobile.entitlements`, `HEXKeyboard/HEXKeyboard.entitlements`, `HEXShared/KeyboardBridge.swift`, `HEXMobile/KeyboardSetup.swift`.

## Invariants

1. **Branding gate:** Every user-facing string must use **ZvuKey**. Flag old Hex and Jex labels. Run `python3 ios/scripts/check-jex-name.py source ios` before committing; `project.yml` also runs source and bundle checks during Xcode builds.
2. **Optional LM fallback:** ZvuKey must compile, pass tests, and type cleanly when `ios/NeuralLM/jex-lm.bin` is absent or `JEX_NEURAL_LM=0`.
3. **Protected fields first:** Credential, email, OTP, and card checks run before any autocorrect, neural LM, learning, or clipboard-history code path.
4. **Deterministic typing benchmarks:** Always pass `SWIFT_DETERMINISTIC_HASHING=1` and `TEST_RUNNER_SWIFT_DETERMINISTIC_HASHING=1` when running `ios/scripts/typing-gate.py`; without deterministic hashing, scores drift between runs.
5. **Swift 5 test target:** `HEXMobileTests` stays on `SWIFT_VERSION: 5.0` in `ios/project.yml` to avoid Swift 6.3.3 compiler crashes on captured mutable test helpers; `HEXMobile` and `HEXKeyboard` stay on Swift 6.
6. **Docs follow code:** Update the relevant area doc in `ios/docs/` (especially `ios/docs/keyboard.md`) in the same commit when keyboard behavior changes.

## Verification commands

```sh
# 1. Branding check (runs on macOS or Linux)
python3 ios/scripts/check-jex-name.py source ios

# 2. Generate Xcode project and run unit tests (macOS with Xcode 26+ and XcodeGen)
cd ios
if [ -f .jex-personal/project.json ]; then
  python3 scripts/personal-project.py
else
  xcodegen generate
fi
xcodebuild test -project HEXMobile.xcodeproj -scheme HEXMobile \
  -destination "id=<SIM_UDID>"

# 3. Deterministic typing gate (Tatoeba set; optional HEX_GATE_HELD_OUT for custom sets)
SWIFT_DETERMINISTIC_HASHING=1 TEST_RUNNER_SWIFT_DETERMINISTIC_HASHING=1 \
  python3 scripts/typing-gate.py run /tmp/jex-gate en --destination "id=<SIM_UDID>"

# 4. Compare without jex-lm.bin
SWIFT_DETERMINISTIC_HASHING=1 TEST_RUNNER_SWIFT_DETERMINISTIC_HASHING=1 \
  TEST_RUNNER_JEX_NEURAL_LM=0 \
  python3 scripts/typing-gate.py run /tmp/jex-gate-nolm en --destination "id=<SIM_UDID>"
```
