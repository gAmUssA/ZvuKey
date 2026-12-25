#!/bin/zsh
# Records the keyboard strip's motion scenes on a simulator: a whole dictation, a cancel, and the
# bar's own transitions, at 1x and 0.25x and with Reduce Motion, in light and dark, each with a
# per-frame trace (motion-trace.ndjson) beside its .mov.
# Usage: SIM_UDID=<udid> [LEASE_OUT=<dir>] scripts/motion-capture.sh [name-prefix]
set -euo pipefail
cd "${0:A:h}/.." || exit 67
: "${SIM_UDID:?}"
tag=${1:-after}
out=${LEASE_OUT:-${TMPDIR:-/tmp}/hex-motion}
dd=${SIM_DD:-${TMPDIR:-/tmp}/hex-motion-dd}
mkdir -p "$out"
command -v xcodegen >/dev/null || { echo "Install XcodeGen first." >&2; exit 67; }
if [[ -f .jex-personal/project.json ]]; then
  uv run --no-project --no-python-downloads --python '>=3.12' python -B scripts/personal-project.py >/dev/null || exit 67
else
  xcodegen generate >/dev/null || exit 67
fi
xcodebuild build -project HEXMobile.xcodeproj -scheme HEXMobile -destination "id=$SIM_UDID" \
  -derivedDataPath "$dd" -quiet > "$out/build.log" 2>&1 || {
  echo "Build failed. See $out/build.log." >&2
  awk '/error:/ && ++errors <= 20' "$out/build.log" >&2
  exit 65
}
app=$(find "$dd/Build/Products" -maxdepth 2 -name 'HEX.app' -path '*iphonesimulator*' | head -1)
[[ -d $app ]] || { echo "no app"; exit 68; }
xcrun simctl bootstatus "$SIM_UDID" -b >/dev/null
xcrun simctl status_bar "$SIM_UDID" override --time 9:41 --batteryState charged --batteryLevel 100 --cellularBars 4 --wifiBars 3
xcrun simctl install "$SIM_UDID" "$app" || exit 69
bundle=$(plutil -extract CFBundleIdentifier raw -o - "$app/Info.plist") || exit 69
container=$(xcrun simctl get_app_container "$SIM_UDID" "$bundle" data) || exit 69
docs="$container/Documents"

stop_capture_app() {
  local message code
  if message=$(xcrun simctl terminate "$SIM_UDID" "$bundle" 2>&1); then
    return 0
  else
    code=$?
  fi
  # A fresh install has no process to terminate.
  if [[ $code == 3 && $message == *"found nothing to terminate"* ]]; then return 0; fi
  printf '%s\n' "$message" >&2
  return "$code"
}

run() { # name seconds args...
  local name=$1 secs=$2; shift 2
  stop_capture_app
  rm -f "$docs/motion-trace.ndjson"
  xcrun simctl launch "$SIM_UDID" "$bundle" --motion-trace "$@" >/dev/null
  sleep 2.6
  xcrun simctl io "$SIM_UDID" recordVideo --codec=h264 --force "$out/$name.mov" &
  local rec=$!
  sleep "$secs"
  kill -INT $rec
  wait "$rec"
  sleep 1.2
  cp "$docs/motion-trace.ndjson" "$out/$name.ndjson"
}

for look in light dark; do
  sfx=${look:/light/}; sfx=${sfx:/dark/-dark}
  run "$tag-full-$look" 8.6 --snap-state "full-keyboard-sequence$sfx"
  run "$tag-cancel-$look" 5.8 --snap-state "full-keyboard-cancel-sequence$sfx"
  run "$tag-strip-$look" 9.4 --snap-state "full-keyboard-strip-sequence$sfx"
  run "$tag-full-slow-$look" 30.5 --snap-state "full-keyboard-sequence$sfx" --motion-slow 4
  run "$tag-cancel-slow-$look" 19.5 --snap-state "full-keyboard-cancel-sequence$sfx" --motion-slow 4
  run "$tag-strip-slow-$look" 33.5 --snap-state "full-keyboard-strip-sequence$sfx" --motion-slow 4
  run "$tag-full-rm-$look" 8.6 --snap-state "full-keyboard-sequence$sfx" --reduce-motion
  run "$tag-strip-rm-$look" 9.4 --snap-state "full-keyboard-strip-sequence$sfx" --reduce-motion
done
stop_capture_app
ls -la "$out"
