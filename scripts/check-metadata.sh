#!/bin/bash
# Checks the App Store listing in fastlane/metadata against App Store Connect's limits, so a
# too-long field is caught here rather than when pasting it in (or by `fastlane deliver`).
set -euo pipefail
cd "$(dirname "$0")/../fastlane/metadata"

status=0
check() {  # file, max characters
  [ -f "$1" ] || { echo "missing: $1"; status=1; return; }
  # Characters, not bytes (Chinese is 3 bytes a character), without the final newline.
  local n; n=$(printf '%s' "$(cat "$1")" | LC_ALL=C.UTF-8 wc -m | tr -d ' ')
  if [ "$n" -gt "$2" ]; then echo "too long: $1 ($n > $2)"; status=1; fi
  if [ "$n" -le 0 ]; then echo "empty: $1"; status=1; fi
}
for locale in en-US zh-Hant; do
  check "$locale/name.txt" 30
  check "$locale/subtitle.txt" 30
  check "$locale/keywords.txt" 100
  check "$locale/promotional_text.txt" 170
  check "$locale/description.txt" 4000
  check "$locale/release_notes.txt" 4000
  for url in privacy_url support_url; do
    grep -q '^https://' "$locale/$url.txt" || { echo "not an https URL: $locale/$url.txt"; status=1; }
  done
done
check review_information/notes.txt 4000
[ $status -eq 0 ] && echo "App Store metadata OK"
exit $status
