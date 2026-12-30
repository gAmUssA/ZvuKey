# Bringing Hex updates into ZvuKey

ZvuKey keeps its iPhone app, keyboard, widgets and build inputs under `ios/`.
[Hex](https://github.com/anomalyco/hex) develops those targets alongside
other platforms on `dev`. Import selected changes into a ZvuKey branch. Merging
the entire upstream branch can restore projects ZvuKey has removed.

## Review the changes

From a clean checkout on `main`, fetch Hex directly. The fork's `upstream`
remote may already track Jex. This command leaves it alone. Building ZvuKey
itself needs only the ZvuKey checkout.

```sh
git fetch --no-tags https://github.com/anomalyco/hex.git refs/heads/dev:refs/remotes/hex/dev
base=bf4eb50ef86d25837b3ef297fa9e8443cc233bea
head=$(git rev-parse --verify 'refs/remotes/hex/dev^{commit}')
git merge-base --is-ancestor "$base" "$head" &&
git log --reverse --oneline "$base..$head" -- ios/ app/AppIcon.icon \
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
| `tools/typing-lm/eval-suites/` | `ios/benchmark/typing/eval-suites/` |
| Shared typing tests and source lexicons | [iOS benchmark inputs and attribution](../benchmark/typing/README.md) |

## Verify the result

Regenerate the [Xcode project](build-and-test.md), preserve signing overrides
and local settings, and verify the app, keyboard and widgets. Check the branding,
[privacy audit](keyboard-research.md#public-builds-have-no-research-collector)
and unit tests. Replay the [typing benchmark](../benchmark/typing/README.md)
when a change can affect typing. Keep the optional neural model out of Git
and check that the keyboard still works without it.

## Build 18 review, December 30, 2026

Four of the 154 commits in the [reviewed range](https://github.com/anomalyco/hex/compare/e8393fe68e734dcf801d2290cc7f8949717fa79e...bf4eb50ef86d25837b3ef297fa9e8443cc233bea)
touched iOS. The shared inputs above were unchanged.

| Hex revision | Decision |
| --- | --- |
| [`cec123dda`](https://github.com/anomalyco/hex/pull/4368) | Show Done during startup on both keyboards when the local capture can queue a stop. Wait for audio on the app path. |
| [`846793391`](https://github.com/anomalyco/hex/pull/4823) | Offer the [Delete slider](keyboard.md#delete-slider) in Labs, off by default. Delay deletion until release so reversing a drag never reinserts text. |
| [`0cb9243f7`](https://github.com/anomalyco/hex/pull/4351) | Defer live autocorrect to `zvukey-yw7e`. Russian has a swipe model only. Measure final accuracy and unwanted edits before enabling correction mid-word. |
| [`6c816951f`](https://github.com/anomalyco/hex/pull/4370) | Keep the existing Quick Fix and dictation controls. A toolbar with undo history needs protected-field and Incognito isolation. |

Two open proposals informed local changes. [Launch checks](https://github.com/anomalyco/hex/pull/1646)
now verify ZvuKey's compiled keyboard metadata, including `mul`, in Fastlane.
The [memory investigation](https://github.com/anomalyco/hex/pull/2400)
inspired two debug counters. Model installation remains an explicit app action.

## Build 4 review, December 20, 2026

The [reviewed range](https://github.com/anomalyco/hex/compare/0866310d664a3e23c0c65f3f9e1f6ed928089d17...e8393fe68e734dcf801d2290cc7f8949717fa79e)
contains 31 iOS commits and two changes to related paths. The checkpoint
marks the end of the review. The four imports each carry a `Hex-Commit`
trailer for future comparisons.

| Hex revision | Decision |
| --- | --- |
| `9a4f6008` | Check microphone APIs on each page load, including idle preparation. Only the user can open ZvuKey. Keep GigaAM and warm sessions first. |
| `b734bd23` | Remove a pair of quotes around a Cohere chunk. Preserve separately quoted phrases. |
| `bdaf2a71` | Test the legacy two-language route with Multilingual enabled. Leave the switch retired. |
| `2c154950` | Add five forms of *postować* to the packed Polish word list with the repacker and membership tests. |

The fork already had the swipe, short-word, prediction, tap and replay
changes (`d0a2be84`, `268d1d47`, `740287d1`, `9d5adf77`, `df03c6ec`,
`49bd2e3d`), streaming resampling (`5d3ad657`), correction editing and
apostrophe learning (`25604a4d`, `ae4212f8`), engine selection and load
guards (`e10d6988`, `124d56f6`, `df55a43c`) and Duo/iPad geometry
(`897f2a4d`). Keep the fork's implementations.

Leave these changes out of build 4.

- German digraph correction (`f91d4d91`) needs a passing accent baseline.
  See `zvukey-agrx`. Keep the existing accuracy thresholds.
- Keep download consent unchanged (`8d93b965`), two-language Apple Speech
  retired (`018516d1`) and English prices literal. The pound rewrite
  (`9872f26a`) also changes prices outside GBP regions.
- Skip the extra Labs switches for numbers, previews, signatures, live
  speech, punctuation, emoji and holding Space (`b096a644`, `dc272060`,
  `71320759`, `62637237`, `61a594d8`, `34945157`, `42856ad6`, `1ce49cb3`).
  ZvuKey already uses corner hints and holds Space for cursor movement.
- Touch bookkeeping and a comment edit (`5a8ce1f2`, `a97a1309`) add no
  behavior. The desktop vocabulary instructions and Android Portuguese
  replay (`02fd5ef8`, `f5357b8f`) change no shared iPhone inputs.
