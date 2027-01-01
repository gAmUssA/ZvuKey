# ZvuKey Principles

These principles guide every feature, upstream merge, and tuning decision in ZvuKey (an iOS keyboard fork of [anomalyco/hex](https://github.com/anomalyco/hex), MIT). Weigh changes against them before writing code.

## 1. Local typing and voice by default

- Audio stays on the iPhone by default. ZvuKey removes its capture file after transcription, cancellation, or failure. Only the [explicit in-app test](docs/adr/0015-in-app-dictation-test.md) keeps a replay in memory until the test closes, the app goes into the background or another capture starts.
- [Remote dictation](ios/relay/README.md) requires a configured relay and a separate opt-in. Explain where audio goes and what the proxy may retain. Switching [providers](ios/relay/providers.md) clears prior consent. Keep credentials on the relay. Once enabled, prefer the selected provider for eligible dictations, including auto-start and shortcuts. Keep Incognito and protected fields local. Never send typed words, surrounding text or app identifiers with audio.
- Work context requires its own opt-in. Only the relay can supply a reviewed profile. Permit a fixed message, search or post hint from eligible keyboard traits. Never use the profile as instructions or include it in diagnostics.
- Keep relay diagnostics with the configured personal relay. Local keyboard diagnostics require separate consent and keep only the latest outcome, model, fallback reason, timing and memory available. Sharing is manual. Never include content, field IDs or device identity in reports.
- Uploading during capture requires a second opt-in. Ordinary uploads never start inference before a verified stop. Only a third, explicit opt-in may send phrases to the model during capture. Show when uploading starts and which engine supplied the result. In every mode, discard incomplete results on cancellation or failure.
- No cloud typing telemetry, no third-party analytics, no remote suggestion servers.
- Incognito mode learns nothing and persists nothing while enabled.

## 2. Typing feel and cursor physics come first

- Keystroke latency, touch responsiveness, and predictable cursor movement outrank every clever feature.
- The space-bar cursor uses a fixed character grid with one move in flight and zero language-model work during a drag. Going back the same distance returns to the same character.
- Vertical cursor movement must stay reliable even when an app's text proxy returns `nil` on one side of the caret at a paragraph or field edge.
- Never load heavy inference models synchronously on the keyboard's hot typing path; keep extension memory tight (iOS kills keyboard extensions aggressively under memory pressure).

## 3. Protected fields stay literal

- Username, email, password, one-time-code, and payment-card fields are fenced **before** any typing scorer, autocorrect engine, learning store, or clipboard-history surface runs.
- Don't fight iOS AutoFill: only Apple's stock keyboard shows system password AutoFill, and iOS auto-swaps it only on secure fields. On username/email fields, show the Passwords chip to hand off cleanly to Apple's keyboard rather than trying to mimic AutoFill.
- Search fields keep quotes and dashes literal.

## 4. Measure before adopting typing or model changes

- Never ship autocorrect, Gaussian, or language-model changes on vibes alone.
- Run the deterministic typing gate (`ios/scripts/typing-gate.py` with `SWIFT_DETERMINISTIC_HASHING=1` and `TEST_RUNNER_SWIFT_DETERMINISTIC_HASHING=1`) before and after every change, and compare with and without `jex-lm.bin` (`TEST_RUNNER_JEX_NEURAL_LM=0` vs. `1`).
- Guard the false-correction ceiling: fixing noisy taps is not worth rewriting correctly spelled words, names, or technical terms.
- If an upstream typing model regresses against your benchmark (with or without `jex-lm.bin`), decline it cleanly rather than forcing it into release.

## 5. Bring your own weights; keep licences clean

- Third-party binary weights (`jex-lm.bin`), raw language packs, APKs, IPAs, and private typing corpora **never** enter Git.
- Code may only be lifted from MIT, Apache-2.0, or BSD-licensed projects, with clear attribution in `THIRD_PARTY_NOTICES.md` and `AcknowledgementsView`.
- Proprietary or copyleft keyboards are reference material for public behavior and UX ideas only — never copy their code, never decrypt binaries, and never redistribute their assets.
- ZvuKey must always build and run cleanly without `jex-lm.bin`, falling back gracefully to Hex's built-in typing model.

## 6. Keep ZvuKey iPhone-only

- Keep Xcode inputs, tests and helpers self-contained under `ios/`.
- [Review and import selected iOS changes](ios/docs/upstream.md) from Hex. Keep other platforms out of the fork.
- Keep upstream Hex's underlying storage keys and code paths intact when pruning UI: retire unwanted Labs switches in `ios/HEXShared/RetiredLabs.swift` so saved user settings migrate cleanly and upstream merges don't conflict.
- Keep user-facing copy branded **ZvuKey** everywhere a person reads it, verified by `ios/scripts/check-jex-name.py`.

## 7. Keep personal signing and secrets out of public repos

- Never commit Apple Developer Team IDs, provisioning profiles, signing certificates, private hostnames, device UDIDs, or personal typing logs to a public fork.
- Keep `ios/project.yml` configurable. The public prefix is `io.gamov.zvukey`. Leave the team empty and signing automatic. Personal builds override the prefix and team in the ignored local project.
