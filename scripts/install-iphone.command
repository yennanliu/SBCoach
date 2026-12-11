#!/bin/bash
# Double-click in Finder to install SBCoach on your iPhone (or restart its 7 days).
# Same as running scripts/install-iphone.sh; see doc/install-on-iphone.md.
"$(dirname "$0")/install-iphone.sh" "$@"
status=$?
echo
read -r -p "Press Return to close this window. "
exit $status
