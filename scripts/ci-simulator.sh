#!/usr/bin/env bash
# Prints SIMULATOR_ID=<udid> for an available iPhone simulator (the last one listed, as CI has used so far).
# Usage in GitHub Actions: scripts/ci-simulator.sh >> "$GITHUB_ENV"
set -euo pipefail
id=$(xcrun simctl list devices available -j | jq -r '[.devices | to_entries[] | select(.key | contains("iOS")) | .value[] | select(.name | startswith("iPhone"))] | last | .udid')
if [ -z "$id" ] || [ "$id" = "null" ]; then
  echo "no iPhone simulator available" >&2
  exit 1
fi
xcrun simctl list devices available | grep "$id" >&2
echo "SIMULATOR_ID=$id"
