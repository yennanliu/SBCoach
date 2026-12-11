#!/bin/bash
# Raise the version in project.yml before an App Store Connect upload.
#   scripts/bump-version.sh            build number + 1 (every upload needs a higher one)
#   scripts/bump-version.sh 0.2.0      new store version, and build number + 1
set -euo pipefail
cd "$(dirname "$0")/.."

# Check everything before writing, so a bad argument leaves project.yml untouched.
if [ $# -gt 0 ] && ! [[ "$1" =~ ^[0-9]+\.[0-9]+(\.[0-9]+)?$ ]]; then
  echo "Version must look like 1.2 or 1.2.3, not \"$1\""; exit 1
fi
build=$(sed -n 's/^ *CURRENT_PROJECT_VERSION: "\([0-9]*\)"/\1/p' project.yml)
[ -n "$build" ] || { echo "CURRENT_PROJECT_VERSION not found in project.yml"; exit 1; }

sed -i '' "s/^\( *CURRENT_PROJECT_VERSION: \)\"$build\"/\1\"$((build + 1))\"/" project.yml
if [ $# -gt 0 ]; then
  sed -i '' "s/^\( *MARKETING_VERSION: \)\"[^\"]*\"/\1\"$1\"/" project.yml
fi
grep -E '^ *(MARKETING_VERSION|CURRENT_PROJECT_VERSION):' project.yml
