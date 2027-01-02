# ZvuKey

ZvuKey is an iPhone keyboard for typing and dictating in English and Russian. This fork builds on [Jex](https://github.com/joelhooks/jex) and [Hex](https://github.com/anomalyco/hex).

> **The optional Gboard neural model is not included.**
> ZvuKey builds and runs out of the box on Hex's built-in typing model and on-device speech models. If you want the optional neural next-word/context LSTM (`jex-lm.bin`), see [Optional neural language model](#3-optional-neural-language-model-jex-lmbin) below for how to extract and convert it yourself from a signed Gboard Android APK.

[Build with an App Group](#2-configure-signing-bundle-ids-and-app-group) so
the keyboard can read your language and split settings. Enable Full Access
and grant microphone permission to use GigaAM from the keyboard. Basic
typing works with Full Access off. Your signing choices stay out of Git.

## Type in English and Russian

Choose **Full** in **ZvuKey → Keyboard**. Open **Languages** and select
any combination of these keyboards.

| Keyboard | What to type |
| --- | --- |
| **English** | Type English on QWERTY. |
| **Русский** | Type Cyrillic directly on ЙЦУКЕН. |
| **Русский (фонетика)** | Type the Cyrillic letters you see. Find **в** in the bottom row on ЯШЕРТЫ or the top row on ЯВЕРТЫ. |
| **Русский (транслит)** | Combine letters as you go. Type `shkola` for `школа`, `zhuk` for `жук` or `ya` for `я`. |

Choose **ЯШЕРТЫ** or **ЯВЕРТЫ** under **Layout → Фонетика**.
Slide across the space bar to change keyboards. Hold it first to move the
cursor. See the [key maps and combinations](ios/docs/keyboard.md#phonetic-russian).

**Swipe typing** is on by default in English, Spanish and all Russian
layouts. Slide through the letters of a word and lift. Try `привет` on
ЙЦУКЕН or either phonetic layout, and `shkola` on Транслит.
Tap a suggestion to replace a word. Recognition runs on your phone and
works offline.

In **Keyboard → Placement**, choose a side for the waveform and for
the small hints on the keys. Set **Word suggestions** to **Left** or
**Right** to put the top match within reach of that thumb. **Auto** keeps
the usual order. See [placement examples](ios/docs/keyboard.md#placement).

For two-thumb typing, turn on **Keyboard → Split in landscape** and rotate
your iPhone. Either space bar changes languages with a swipe. During
dictation the dots rise with your voice and settle when you pause. Tap
**✓** to finish or **×** to discard the recording.

## Check grammar with Quick Fix

Select text or put the cursor at the end of your message. Tap **Quick Fix**
in the keyboard, compare the suggestion with the original, then tap
**Apply** or **×**. Tap the undo arrow to restore your words.

[Quick Fix](ios/docs/keyboard.md#quick-fix) runs on your iPhone. Select a
Russian word such as `малако` to see spelling choices, including `молоко`.
Spelling and basic English and Russian checks work without a download.
Try `She go to work.` or `Она пришел домой.` in Notes. For a number and a
noun, try `Мне нужно три билет.` and look for `Мне нужно три билета.`
In a chat, try `Дети играет в парк`. Quick Fix suggests `Дети играют в парке`
and leaves off the final period.

For more Russian sentence checks, open **ZvuKey → Keyboard → Quick Fix**.
Download the [grammar pack](ios/docs/russian-grammar.md) (102 MB) and tap
the example `мама купил хлеб`. Switch to ZvuKey and tap **Quick Fix**
to review `мама купила хлеб`. You can remove the pack from the same screen.

## Review dictation

Turn on **Dictation → Dictation review → Review after dictation** for
Russian punctuation and capitalization. Enable **English spelling** if
English dictation sometimes comes out in Cyrillic. For example, ZvuKey
can suggest `I need this by Friday.` for `I need this by фрайдей.`
Enable **Developer terms** separately for spellings such as GitHub.

Dictate from the keyboard and tap **Review** if an offer appears.
Tap **Apply** to use it or **×** to keep your original words.

The built-in checks work offline. The optional 30 MB
[punctuation model](ios/docs/russian-dictation-review.md) can suggest
additional commas and question marks. You can remove it independently
of the grammar pack.

## Choose where dictation runs

**On-device is the default.** To keep it that way, follow the
[iPhone build instructions](#full-installation-instructions-ios) and skip the
relay. You don't need a server, API key or optional typing model.

For a whole sentence in English, turn on
[**Dictation → Language and translation → English only**](ios/docs/dictation.md#english-only).
ZvuKey uses an available Parakeet V2 or Apple Speech on the iPhone.
Look beside **Undo** for the model name. Turn the switch off to resume
your saved language and model.

For short messages in one language on iOS 26 or later, try
[**TinyASR Lite (Experimental)**](ios/docs/dictation.md#tinyasr-lite).
In **Dictation → Models and downloads**, download the optional 35 MB pack, pick Russian, English
or Ukrainian, and end the app’s mic session. The keyboard processes
speech locally and inserts the words when you tap the checkmark.

For mixed Russian and English, go to **ZvuKey → Dictation → Models and downloads**.
Download **GigaAM Multilingual v2** (about 828 MB) or the smaller **GigaAM Dev**
(about 255 MB), then tap **Use**. Both run offline once installed. Keep
**Remote dictation** off for local-only recognition.

For longer switches between languages, try Multilingual v2. For programming
terms, try Dev. To use Parakeet Ultra on a supported iPhone, choose **Standard
speech models**, then **Parakeet Ultra**.
See the [synthetic speech comparison](ios/benchmark/dictation/README.md).

Tap the dictation key, open ZvuKey when prompted, and return to your text
field. Tap **✓** when you finish speaking. **Keep mic warm** lets you
start subsequent recordings from the keyboard during the selected time.
On iOS 26 or later, try **GigaAM Dev in keyboard (experimental)** after
selecting Dev. With Full Access and enough memory, you can dictate without
opening ZvuKey even when the mic session is off.
See [model choices, privacy and troubleshooting](ios/docs/dictation.md#russian-and-english-on-device).

The optional relay supports several providers. Configure it only if you want remote dictation.

| Option | Setup |
| --- | --- |
| iPhone only | Leave remote dictation off. Apple Speech, Parakeet, GigaAM and TinyASR Lite work locally. |
| Your own speech server | [Try whisper.cpp on CPU](ios/relay/README.md#try-whispercpp-on-cpu) or [run Speaches](ios/relay/providers.md#local-speech-server). |
| OpenAI, Groq or another compatible endpoint | [Configure the transcription API](ios/relay/providers.md#hosted-transcription) with your own server-side key. |
| Astra | [Use a private Responses proxy](ios/relay/providers.md#astra-through-cliproxyapi). |
| Switch among them | [List multiple providers on one relay](ios/relay/providers.md#several-providers-on-one-relay). |

**[Set up a private relay and build ZvuKey](ios/relay/README.md)**, then open
**Settings → Labs → Dictation → Provider**. Pick a name and turn on **Remote
dictation** or **Astra dictation**. Turn that switch off at any time to go
back to on-device speech. Switching providers turns it off too. Check the
new destination before enabling it again. The list comes from your server,
so you can update it without rebuilding the phone app. A build without the
private relay plist hides these controls.

ZvuKey prefers the selected provider for eligible recordings, including
auto-start and shortcuts. If it fails, ZvuKey uses the iPhone. Tap the
[cloud or phone icon](ios/docs/keyboard.md#where-dictation-ran) to see
which engine ran. Right under the remote switch, [diagnostics](ios/docs/dictation.md#diagnostics)
show your last eligible result, the wait after Stop and what to try if
the phone took over. Tap for the last 20 attempts or an audio-free relay
check. Timing and outcome reports go to your relay without audio or text.

Each extra switch starts off.

- **Stream while speaking** uploads to your relay during capture. Otherwise
  the phone waits for Stop.
- **Transcribe during pauses** lets your relay send up to two early phrases
  and a final piece to the provider. ZvuKey inserts one transcript. A cancelled
  recording can already have reached the provider.
- **[Work context](ios/relay/README.md#work-context)** gives a prompt-capable
  provider names and project details from your server on each call and
  raises the audio limit from 30 to 60 seconds. ZvuKey can indicate a message,
  search or post. App names and text around the cursor stay private.

Review the provider and proxy retention policies. They may keep audio,
transcripts or the work profile, including on failure.

For true incremental recognition, see the [Scribe v3 Live investigation](ios/relay/scribe-live.md).
The offline experiment doesn't add a provider to the app.

## What ZvuKey adds over upstream Hex iOS

- **[Keyboard words in dictation](ios/docs/dictation.md#keyboard-words-in-dictation)** in Labs lets Apple Speech use names the keyboard has learned. These hints stay on the iPhone. Your custom vocabulary comes first.
- **[Slide onto Delete](ios/docs/keyboard.md#slide-onto-delete)** in Labs lets you recover from landing on a neighboring letter. Slide onto the key once to delete, then hold to repeat.

- **Gboard-style key hints** on English QWERTY letter keys (`1–0`, `@#$%&-():`, `"' ,.!?/`), with long-press callouts opening directly on the hint.
- **Space-bar cursor control** with a fixed character grid horizontally and line-by-line vertical movement (including across one-sided/nil proxy context at paragraph edges), plus configurable cursor speed and long-press delay.
- **Optional neural context LM (`ContextLanguageModel`)** that runs a compact int8 word-level LSTM over the sentence so far (via Accelerate, mmapped) to blend with Hex's spatial decoder and power next-word predictions in the strip.
- **Protected-field fencing & Passwords chip:** username, email, one-time-code, and card fields stay literal (no autocorrect or clipboard-history leakage), with a quick Passwords chip on sign-in fields to hand off to Apple's AutoFill keyboard.
- **Incognito mode** (nothing learned or kept while enabled), opt-in **Clipboard History**, swipe learning from tapped words, one-shot keep, and a pruned Labs surface.

### Teach the keyboard your words

- In **Settings › Labs › Typing**, enable **Pull down to undo autocorrect**.
  If Space changes a word, drag down from the suggestion bar about one key
  height to restore the original and keep the space.
- Enable **Don't suggest words** in the same section. Hold a suggestion and
  tap **Don't suggest**. Tap × beside the word in Labs to allow it again.
  Holding the word you typed still offers **Add to vocabulary**.
- Open **Typing insights** to edit or remove a learned fix individually.
- To [bring desktop vocabulary to ZvuKey](ios/docs/keyboard.md#bring-your-desktop-vocabulary-to-zvukey),
  run this from the repository root with desktop Hex open. Open the resulting
  file in ZvuKey and review the terms before adding them.

```sh
hex vocabulary list --json | python3 ios/scripts/export-vocabulary.py ~/my-words.hexwords
```

The file stays local until you move it. Sound-alikes become dictation replacements
on iPhone, so the exporter leaves them out unless you pass `--include-sounds-like`.

---

## Full installation instructions (iOS)

### Prerequisites

- macOS with **Xcode 26+** and iOS 18+ SDK (iOS 26+ recommended for in-keyboard Apple Speech dictation)
- **[XcodeGen](https://github.com/yonaskolb/XcodeGen) 2.46.0+** (`brew install xcodegen`)
- An **Apple Developer account** (a paid membership is required for App Group sharing between the host app and keyboard extension; a free account can build in no-App-Group mode using `ios/Signing/none.entitlements`)
- **Python 3.12+** and **[uv](https://docs.astral.sh/uv/)** for the [keyboard decoder](ios/docs/build-and-test.md#check-gigaam-with-synthetic-speech) and [grammar runtime](ios/docs/russian-grammar.md#building-the-app).
- Optional, for converting `jex-lm.bin`: `xz` and [`apkeep`](https://github.com/EFForg/apkeep) (or any verified Gboard Android APK)

### 1. Clone the repo

The entire iPhone project lives in [`ios/`](ios/README.md). A shallow
clone skips the older Hex history and includes everything needed to build.

```sh
git clone --depth 1 https://github.com/gAmUssA/ZvuKey.git
cd ZvuKey
```

### 2. Configure signing, bundle IDs, and App Group

In Xcode, sign in to your Apple account. From the repository root, use
your ten-character Apple Developer Team ID and a lowercase reverse-DNS
identifier you own. Replace the example values first. To update an existing
installation, keep its bundle ID and App Group.

```sh
python3 ios/scripts/personal-project.py --team YOURTEAMID --bundle-id net.yourdomain.zvukey
```

The generator configures Automatic signing, the app, keyboard and widget
bundle IDs, the handoff URL scheme and `group.net.yourdomain.zvukey` for the
app and keyboard. It writes the local project and ignored `ios/.jex-personal/`
files. Xcode handles provisioning when you build.

**Using a free account?** Add `--no-app-group` to the command. That gives
you a standalone keyboard with Apple Speech on supported devices. Shared
settings, keyboard access to the app's models and relay setup require an
App Group. See the [signing guide](ios/Signing/README.md) for both modes,
manual profiles and troubleshooting.

To regenerate with the same settings, run `python3 ios/scripts/personal-project.py`.
Plain `xcodegen generate` uses ZvuKey's default `io.gamov.zvukey` prefix
with no team selected.

For a local simulator run or an unsigned iPhone archive, follow the
[ZvuKey TestFlight guide](ios/docs/testflight.md). It includes a check for
GigaAM Dev on its own. Signing and uploading each have a separate command.

### 3. Optional: neural language model (`jex-lm.bin`)

ZvuKey's `ContextLanguageModel` looks for `ios/NeuralLM/jex-lm.bin` at build time (`ios/project.yml` includes it as an optional resource in both `HEXMobile` and `HEXKeyboard`, and `ios/.gitignore` keeps `ios/NeuralLM/*.bin` out of Git). **Skip this step if you want to run on Hex's built-in typing model alone.**

To build `jex-lm.bin` yourself from Gboard's English (`en-840`) language pack:

#### 3a. Pull a signed Gboard Android APK

Download `com.google.android.inputmethod.latin` from a mirror that preserves Google's original signature, such as APKPure via [`apkeep`](https://github.com/EFForg/apkeep) or [APKMirror](https://www.apkmirror.com/apk/google-inc/gboard/):

```sh
mkdir -p /tmp/gboard-lm && cd /tmp/gboard-lm
apkeep -a com.google.android.inputmethod.latin -d apk-pure \
  -o acknowledge_dangers=true,arch=arm64-v8a .
```

If you downloaded an `.xapk` bundle, unzip it to extract the base `com.google.android.inputmethod.latin.apk`:

```sh
unzip -o com.google.android.inputmethod.latin*.xapk -d unpacked
APK=unpacked/com.google.android.inputmethod.latin.apk
```

Verify the APK signature before reading anything from it (treat APKs as untrusted data and never execute binaries from them):

```sh
apksigner verify --print-certs "$APK"
# Expected Google Gboard signing cert SHA-256:
# f0fd6c5b410f25cb25c3b53346c8972fae30f8ee7411df910480ad6b2d60db83
```

#### 3b. Read the `en-840` pack URL and checksums from the APK's manifest

Gboard stores its dictionary superpacks manifest as a JSON resource inside `res/` (the obfuscated filename varies across APK releases). Extract the `en-840` (US English) entry directly from the APK zip:

```sh
python3 - "$APK" <<'PY'
import json, sys, zipfile

with zipfile.ZipFile(sys.argv[1]) as z:
    for info in z.infolist():
        if not info.filename.endswith(".json") or info.file_size > 2_000_000:
            continue
        raw = z.read(info)
        if b'"en-840"' not in raw or b'"metadataEntries"' not in raw:
            continue
        manifest = json.loads(raw)
        for entry in manifest.get("metadataEntries", []):
            if entry.get("locale") == "en-840":
                print(json.dumps(entry, indent=2))
                raise SystemExit(0)
raise SystemExit("en-840 entry not found in APK")
PY
```

That prints a JSON object with `url`, `checksum` (MD5 of the downloaded xz-compressed file), and `md5_checksum` (MD5 of the decompressed `.dict` file).

#### 3c. Download, verify, and decompress the dictionary pack

```sh
curl -fsSL "<url from step 3b>" -o en-840.dict.xz

# Verify compressed MD5 matches `checksum` (use `md5 -q` on macOS, `md5sum` on Linux):
md5 -q en-840.dict.xz

# Decompress and verify uncompressed MD5 matches `md5_checksum`:
xz -dc en-840.dict.xz > en-840.dict
md5 -q en-840.dict
```

#### 3d. Convert to `ios/NeuralLM/jex-lm.bin`

From the root of your `ZvuKey` clone, run [`ios/scripts/convert-gboard-lm.py`](ios/scripts/convert-gboard-lm.py) via `uvx` (no global Python dependencies required):

```sh
uvx --from tflite --with numpy --with marisa-trie \
  python -I ios/scripts/convert-gboard-lm.py \
  /tmp/gboard-lm/en-840.dict \
  ios/NeuralLM/jex-lm.bin \
  --check
```

With `--check`, the script prints sample next-word predictions (for phrases like `"thank"`, `"see you"`, `"let me"`, `"I want to go"`, `"can you"`) to confirm the weights and vocabulary table decoded cleanly. The output is ~6.6 MB (`JXLM` v1 format). Clean up `/tmp/gboard-lm` once done.

### Optional remote dictation

If you want [a provider other than the iPhone](#choose-where-dictation-runs),
configure a shared App Group and add your [ignored relay plist](ios/relay/README.md#3-build-and-try-the-lab)
before the final build. Omit the file for a local-only build.

### 4. Install on your iPhone

If you added the model or relay file after step 2, regenerate once from the
repository root so Xcode sees the new resources.

```sh
python3 ios/scripts/personal-project.py
```

#### Option A: Install with Xcode (simplest)

1. Open `ios/HEXMobile.xcodeproj` in Xcode.
2. Verify your Team under **Signing & Capabilities** for `HEXMobile`, `HEXKeyboard` and `HEXWidgets`.
3. Plug in your iPhone, choose the `HEXMobile` scheme and your device, and press **Run** (`⌘R`).

#### Option B: Build from the command line

```sh
python3 ios/scripts/personal-project.py
cd ios
xcodebuild -project HEXMobile.xcodeproj \
  -scheme HEXMobile \
  -configuration Release \
  -destination 'generic/platform=iOS' \
  -archivePath build/ZvuKey.xcarchive \
  archive
```

For manual provisioning profiles (or CI/OTA signing), pass `HEX_CODE_SIGN_STYLE=Manual` along with `HEX_PROFILE_APP`, `HEX_PROFILE_KEYBOARD`, and `HEX_PROFILE_WIDGETS` (see [`ios/Signing/README.md`](ios/Signing/README.md)).

### 5. Enable ZvuKey on your iPhone

1. Launch **ZvuKey** once and complete onboarding (microphone permission and on-device speech model download).
2. Open iOS **Settings › General › Keyboard › Keyboards › Add New Keyboard…** and select **ZvuKey**.
3. Tap **ZvuKey** in your keyboard list and turn on **Allow Full Access** (required for on-device dictation, haptics, clipboard features, and App Group settings sharing).
4. Switch to ZvuKey with the globe key (`🌐`).

---

## Other models, assets, and benchmarks

- **On-device speech & cleanup models:** Parakeet V2 (`FluidAudio`), Apple Speech, and `CleanupTaggerV3` are downloaded on demand by the host iOS app into the device container. You do not need to pre-fetch them before building.
- **Emoji index:** Pre-generated and committed under `ios/`. If you edit `ios/scripts/emoji-aliases-en.txt`, regenerate it with `ios/scripts/build-emoji-data.py`.
- **Unit tests (iOS Simulator):**
  ```sh
  python3 ios/scripts/personal-project.py
  cd ios
  xcodebuild test -project HEXMobile.xcodeproj -scheme HEXMobile \
    -destination "id=<SIM_UDID>"
  ```
- **Typing accuracy gate & replay benchmarks:**
  - `ios/scripts/typing-gate.py` runs deterministic autocorrect benchmarks against the checked-in Tatoeba test set out of the box.
  - To compare with and without `jex-lm.bin`, run with `JEX_NEURAL_LM=0` (`TEST_RUNNER_JEX_NEURAL_LM=0` under `xcodebuild`).
  - To benchmark against your own sentence corpus, generate noisy tap sets with `ios/scripts/make-noisy-set.py` and point `HEX_GATE_HELD_OUT` at that directory.
  - To replay real recorded touch/swipe datasets, see [`ios/benchmark/typing-replay/README.md`](ios/benchmark/typing-replay/README.md).

---

## Maintaining your own fork & tracking upstream Hex

ZvuKey keeps its app, keyboard, widgets, tests and optional dictation relay under
`ios/`. Follow [Bringing Hex updates into ZvuKey](ios/docs/upstream.md) to
identify and import individual iOS changes. A full merge from Hex can
restore unrelated projects. After importing, rerun the
[personal project generator](ios/Signing/README.md) without flags to pick
up changes to `ios/project.yml`.

### Check these files when importing changes

- **`ios/project.yml`** — keep the parameterized signing variables (`HEX_BUNDLE_ID_PREFIX`, `HEX_CODE_SIGN_STYLE`), the optional `NeuralLM/jex-lm.bin` resource on both `HEXMobile` and `HEXKeyboard`, and `SWIFT_VERSION: 5.0` on `HEXMobileTests`.
- **`ios/HEXMobile/Settings/ExperimentsSettingsPage.swift` & `ios/HEXShared/RetiredLabs.swift`** — decide whether to expose new upstream Labs switches or retire them in `RetiredLabs`.
- **`ios/HEXShared/FullKeyboard/TypingDecoder.swift` & `AutocorrectEngine*.swift`** — preserve `ContextLanguageModel` blending and the protected-field literal fence (credential, email, OTP, and card fields must stay literal before any scorer runs).
- **`ios/HEXMobile/Localizable.xcstrings`** — update any new user-facing `"Hex"` strings to `"ZvuKey"`.

### Verify before installing on your phone

Run these checks after every upstream import or Gboard pack refresh:

1. **Branding check:** `python3 ios/scripts/check-jex-name.py source ios` (checks for old Hex and Jex display names).
2. **Project gen + unit tests:**
   ```sh
   python3 ios/scripts/personal-project.py
   cd ios
   xcodebuild test -project HEXMobile.xcodeproj -scheme HEXMobile -destination "id=<SIM_UDID>"
   ```
3. **Typing accuracy A/B:** run the [typing gate](ios/benchmark/typing/README.md) with both deterministic hashing variables set and compare before vs. after (and `TEST_RUNNER_JEX_NEURAL_LM=0` vs. `1`). Upstream typing-model changes can occasionally regress accuracy when combined with `jex-lm.bin`, so measure before adopting them.
4. **On-device smoke test:** install on your iPhone and verify space-bar cursor movement (left/right and up/down at paragraph edges), the Passwords chip on email/login fields, voice dictation, and Full Access.

### Refreshing the Gboard language pack later

Google periodically updates the `en-840` dictionary pack inside newer Gboard Android APKs. To refresh `jex-lm.bin`, re-run [Step 3](#3-optional-neural-language-model-jex-lmbin) on a newer signed Gboard APK, confirm sample predictions with `--check`, and run `ios/scripts/typing-gate.py` to make sure the new weights improve (or at least don't regress) word error rate before rebuilding.

---

## Principles & agent skills

For Codex guidance, run `acr install github:gamussa/coding-policy` followed by `acr check`. The [ACR manifest](https://github.com/jbaruch/agentic-context-registry/blob/main/docs/dependencies.md) selects Codex and install-time freshness. Keep the generated lock, skills, hooks and managed block local. [Beans](https://github.com/hmans/beans) owns `.beans.yml` and the records in `.beans/`. Use `beans list` to see work and `beans check` to check links.

- **[`PRINCIPLES.md`](PRINCIPLES.md)** — The seven design and engineering principles governing ZvuKey (local-first privacy, typing feel & cursor physics, literal protected fields, deterministic benchmarking, BYO weights & clean licensing, iPhone-only scope, and keeping personal signing secrets out of public repos).
- **[`ios/AGENTS.md`](ios/AGENTS.md)** — Agent guide for the ZvuKey iOS codebase, file map, invariants, and verification commands.
- **[`skills/jex-fork-setup/SKILL.md`](skills/jex-fork-setup/SKILL.md)** — Forking ZvuKey, configuring signing/bundle IDs/App Group (or no-App-Group mode), building, and installing on an iPhone.
- **[`skills/jex-gboard-lm/SKILL.md`](skills/jex-gboard-lm/SKILL.md)** — Pulling a signed Gboard Android APK, verifying its signature and manifest checksums, converting `en-840` to `ios/NeuralLM/jex-lm.bin`, and A/B benchmarking it.
- **[`skills/jex-upstream-sync/SKILL.md`](skills/jex-upstream-sync/SKILL.md)** — Monitoring `anomalyco/hex` (`dev`), selecting and applying upstream iOS patches, resolving ZvuKey conflict hotspots, and running the verification gate.

---

## Documentation & upstream Hex

[mgonto/Gontex](https://github.com/mgonto/gontex/tree/364f0864cca2ab5852bfe146c962760ce0ebcc9f)
inspired the keyboard hints, near-miss Delete gesture, inline diagnostics,
personal setup flow and [live speech experiment](ios/relay/scribe-live.md).

- iOS architecture, keyboard behavior, dictation, build/test, and verification docs live in [`ios/README.md`](ios/README.md) and [`ios/docs/`](ios/docs/).
- ZvuKey is a fork of [joelhooks/jex](https://github.com/joelhooks/jex), derived from [anomalyco/hex](https://github.com/anomalyco/hex) (MIT License; see [`LICENSE`](LICENSE) and [`THIRD_PARTY_NOTICES.md`](THIRD_PARTY_NOTICES.md)). For desktop Hex, Android, the CLI and the SDK, see [upstream Hex](https://github.com/anomalyco/hex/tree/dev).
