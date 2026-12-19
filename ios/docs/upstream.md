# Bringing Hex updates into ZvuKey

ZvuKey keeps its iPhone app, keyboard, widgets and build inputs under `ios/`.
[Hex](https://github.com/anomalyco/hex) develops those targets alongside
other platforms on `dev`. Import selected changes into a ZvuKey branch. Merging
the entire upstream branch can restore projects ZvuKey has removed.

## Review the changes

From a clean checkout on `main`, add the upstream remote once. If it already
exists, check that it points to `anomalyco/hex`. This fetch is for maintainers.
Building ZvuKey itself needs only the ZvuKey checkout.

```sh
git remote get-url upstream || git remote add upstream https://github.com/anomalyco/hex.git
git fetch --no-tags upstream dev
base=0866310d664a3e23c0c65f3f9e1f6ed928089d17
git log --reverse --oneline "$base"..upstream/dev -- ios/ app/AppIcon.icon \
  'scripts/audit-ios-privacy.*' scripts/test_audit_ios_privacy.py \
  tests/fixtures/hex-words/ tests/fixtures/vocabulary/ docs/specs/hex-words.md \
  src/dictation/cleanup/v2/fixtures/ tools/typing-lm/eval-suites/ \
  android/benchmark/typing/ android/app/src/main/assets/typing/
```

## Import one change

Choose a non-merge commit from that list. Inspect the entire change first,
including dependencies outside `ios/`. Apply just the iOS patch on a branch.

```sh
git switch -c sync/hex-ios
commit=$(git rev-parse --verify "${HEX_COMMIT:?Set HEX_COMMIT to the reviewed commit}^{commit}")
git show --stat "$commit"
git diff --binary "$commit^" "$commit" -- ios/ | git apply --3way --index
git diff --cached --stat
```

Skip the patch command for a change entirely outside `ios/`. Port relevant
parts by hand using the table below. Retain ZvuKey changes and resolve conflicts
before continuing. Review `git diff --cached` for unrelated files and record
the Hex commit in the ZvuKey commit message. Once the whole range has been
reviewed, advance `base` above to the last reviewed upstream commit.

| In upstream Hex | In ZvuKey |
| --- | --- |
| `app/AppIcon.icon` | `ios/AppIcon.icon` |
| `scripts/audit-ios-privacy.*` and its test | `ios/scripts/` with paths relative to `ios/` |
| `tests/fixtures/hex-words/` and `docs/specs/hex-words.md` | `ios/Fixtures/hex-words/` and `ios/docs/specs/hex-words.md` |
| `tests/fixtures/vocabulary/` | Selected synthetic WAVs and matching checksums in `ios/Fixtures/vocabulary/` |
| `src/dictation/cleanup/v2/fixtures/` | `ios/Fixtures/cleanup/fixtures/` |
| `tools/typing-lm/eval-suites/` | `ios/benchmark/typing/eval-suites/` |
| Shared typing tests and source lexicons | [iOS benchmark inputs and attribution](../benchmark/typing/README.md) |

## Verify the result

Regenerate the [Xcode project](build-and-test.md), preserve signing overrides
and local settings, and verify the app, keyboard and widgets. Check the branding,
[privacy audit](keyboard-research.md#public-builds-have-no-research-collector)
and unit tests. Replay the [typing benchmark](../benchmark/typing/README.md)
when a change can affect typing. Keep the optional neural model out of Git
and check that the keyboard still works without it.
