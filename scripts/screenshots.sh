#!/bin/bash
# App Store screenshots, English and Traditional Chinese, on the largest iPhone Simulator.
#   scripts/screenshots.sh ["iPhone 17 Pro Max"]      (make screenshots [SHOTS_SIM=...])
# Writes build/screenshots/en/*.png and build/screenshots/zh-Hant/*.png.
# App Store Connect needs the 6.9" size (1320×2868 or 1290×2796); smaller iPhones are scaled from it.
set -euo pipefail
cd "$(dirname "$0")/.."

SIM="${1:-iPhone 17 Pro Max}"
RESULT=build/StoreScreenshots.xcresult
OUT=build/screenshots

udid=$(xcrun simctl list devices available -j | jq -r --arg name "$SIM" \
  '[.devices[][] | select(.name == $name)] | first | .udid // empty')
[ -n "$udid" ] || { echo "No available Simulator named \"$SIM\". Pick one from: xcrun simctl list devices"; exit 1; }

xcrun simctl boot "$udid" 2>/dev/null || true
xcrun simctl bootstatus "$udid" -b >/dev/null
# The status bar Apple uses in its own marketing: 9:41, full battery and signal.
xcrun simctl status_bar "$udid" override --time 9:41 --batteryState charged --batteryLevel 100 \
  --cellularMode active --cellularBars 4 --wifiBars 3 --operatorName ""

xcodegen generate >/dev/null
rm -rf "$RESULT" "$OUT"
TEST_RUNNER_SBCOACH_STORE_SCREENSHOTS=1 xcodebuild test -project SBCoach.xcodeproj -scheme SBCoach \
  -only-testing:SBCoachUITests/StoreScreenshotTests -destination "id=$udid" \
  -resultBundlePath "$RESULT" -quiet

raw=build/screenshots-raw
rm -rf "$raw" && mkdir -p "$raw"
xcrun xcresulttool export attachments --path "$RESULT" --output-path "$raw" >/dev/null
# manifest.json maps each exported file to the attachment name: store-<language>-<n>-<screen>.
jq -r '.[].attachments[] | [.exportedFileName, .suggestedHumanReadableName] | @tsv' "$raw/manifest.json" |
while IFS=$'\t' read -r file name; do
  [[ "$name" == store-* ]] || continue
  name="${name#store-}"; lang="${name%%-[0-9]*}"; rest="${name#"$lang"-}"
  rest="${rest%%_[0-9]*_*}"; rest="${rest%.png}"
  mkdir -p "$OUT/$lang"
  cp "$raw/$file" "$OUT/$lang/$rest.png"
done
rm -rf "$raw"
xcrun simctl status_bar "$udid" clear

echo "Screenshots:"
find "$OUT" -name '*.png' | sort | while read -r f; do
  echo "  $f  $(sips -g pixelWidth -g pixelHeight "$f" | awk '/pixel/ {printf "%s ", $2}')"
done
