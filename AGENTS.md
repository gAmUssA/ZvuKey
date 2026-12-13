# Jex development

This is the iPhone fork. Work from `main`. The app, keyboard, widgets, tests
and Xcode inputs live in [ios/](ios/README.md). Use the
[upstream guide](ios/docs/upstream.md) for selected Hex updates. Keep
the checkout independent of the desktop, Android, website and SDK trees.

Read [the iOS guide](ios/AGENTS.md) and [principles](PRINCIPLES.md) before
changing behavior. Keep the [personal setup](ios/Signing/README.md) and
[optional relay](ios/relay/README.md) usable from a fresh clone.

- Keep secrets, endpoints, downloaded weights, personal typing logs and audio
  out of Git. Use synthetic fixtures. Never play live audio in automated tests.
- Preserve the app and keyboard's shared settings, protected-field checks,
  optional local model fallback and on-device dictation default.
- Update relevant [iOS docs](ios/docs/) when behavior changes. Keep user-facing
  copy branded Jex and leave compatible storage keys and file formats intact.
- Run `python3 ios/scripts/check-jex-name.py source ios`. On a Mac, regenerate
  the project, run `ios/scripts/audit-ios-privacy.sh --source-only`, then run
  [the iPhone tests](ios/docs/build-and-test.md). Use both deterministic hashing
  variables from the [typing gate](ios/benchmark/typing/README.md) for replays.
- Treat signing, publishing and installation as separate from local testing.
