#!/bin/bash
# Build SBCoach, install it on the iPhone connected to this Mac, and open it, in one step.
# It takes care of the parts that need no human: the Team ID (read from Xcode), the iPhone's UDID,
# pairing, a bundle ID nobody else has registered, and a fresh signing profile, and it waits on the
# few steps only you can do on the phone (Trust, Developer Mode, trusting the developer).
#
# Usage (from anywhere; `make device` and scripts/install-iphone.command run the same thing):
#   scripts/install-iphone.sh                  install, or reinstall to restart the 7 days
#   scripts/install-iphone.sh --auto-refresh on   reinstall by itself every day the install has
#                                                 2 days or less left and the iPhone is in reach
#   scripts/install-iphone.sh --auto-refresh off
#   scripts/install-iphone.sh --refresh-if-expiring DAYS   reinstall only when DAYS or fewer are
#                                                 left (what the daily job runs)
#   scripts/install-iphone.sh --forget         forget the saved team, iPhone and bundle ID
#
# TEAM, DEVICE and BUNDLE_ID in the environment override what it finds. The choices are saved in
# ~/.config/sbcoach/device.env, so later runs ask nothing.
# Guide: doc/install-on-iphone.md (English) and doc/device-and-app-store-zh-tw.md (繁中).
set -euo pipefail

repo="$(cd "$(dirname "$0")/.." && pwd)"
config_dir="${XDG_CONFIG_HOME:-$HOME/.config}/sbcoach"
config="$config_dir/device.env"
agent_label="app.sbcoach.refresh-iphone"
agent_plist="$HOME/Library/LaunchAgents/$agent_label.plist"
log_file="$HOME/Library/Logs/sbcoach-refresh-iphone.log"
derived="$repo/build/device"
app="$derived/Build/Products/Debug-iphoneos/SBCoach.app"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

say() { printf '\n==> %s\n' "$*"; }
note() { printf '    %s\n' "$*"; }
die() { printf '\nError: %s\n' "$*" >&2; exit 1; }
interactive() { [ -t 0 ]; }
wait_enter() { interactive && { printf '    Press Return when done (Ctrl-C to stop) '; read -r _; }; }

refresh_days=""
case "${1:-}" in
  "") ;;
  --refresh-if-expiring) refresh_days="${2:?--refresh-if-expiring needs a number of days}" ;;
  --forget) rm -f "$config"; echo "Forgot $config"; exit 0 ;;
  --auto-refresh)
    case "${2:-}" in
      on)
        mkdir -p "$(dirname "$agent_plist")" "$(dirname "$log_file")"
        cat >"$agent_plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>Label</key><string>$agent_label</string>
  <key>ProgramArguments</key>
  <array>
    <string>$repo/scripts/install-iphone.sh</string>
    <string>--refresh-if-expiring</string>
    <string>2</string>
  </array>
  <key>EnvironmentVariables</key>
  <dict><key>PATH</key><string>/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin</string></dict>
  <key>StartCalendarInterval</key><dict><key>Hour</key><integer>10</integer><key>Minute</key><integer>0</integer></dict>
  <key>RunAtLoad</key><true/>
  <key>StandardOutPath</key><string>$log_file</string>
  <key>StandardErrorPath</key><string>$log_file</string>
</dict>
</plist>
EOF
        launchctl bootout "gui/$(id -u)/$agent_label" 2>/dev/null || true
        launchctl bootstrap "gui/$(id -u)" "$agent_plist"
        echo "Auto-refresh on: every day at 10:00 (and at login), reinstalls when 2 days or less are left."
        echo "It runs this checkout: $repo"
        echo "Log: $log_file"
        exit 0 ;;
      off)
        launchctl bootout "gui/$(id -u)/$agent_label" 2>/dev/null || true
        rm -f "$agent_plist"
        echo "Auto-refresh off."
        exit 0 ;;
      *) die "--auto-refresh takes on or off" ;;
    esac ;;
  -h|--help) awk 'NR == 1 { next } !/^#/ { exit } { sub(/^# ?/, ""); print }' "$0"; exit 0 ;;
  *) die "unknown option $1 (see --help)" ;;
esac

[ -n "$refresh_days" ] && echo "--- $(date '+%Y-%m-%d %H:%M') refresh check"

# Saved choices; the environment wins over them.
env_team="${TEAM:-}" env_device="${DEVICE:-}" env_bundle="${BUNDLE_ID:-}"
TEAM="" DEVICE="" BUNDLE_ID="" EXPIRES=""
# shellcheck disable=SC1090
[ -f "$config" ] && . "$config"
TEAM="${env_team:-$TEAM}" DEVICE="${env_device:-$DEVICE}" BUNDLE_ID="${env_bundle:-$BUNDLE_ID}"

save_config() {
  mkdir -p "$config_dir"
  printf 'TEAM=%q\nDEVICE=%q\nBUNDLE_ID=%q\nEXPIRES=%q\n' "$TEAM" "$DEVICE" "$BUNDLE_ID" "$EXPIRES" >"$config"
}

# Days from now until an ISO date like 2026-12-18T00:24:48Z (negative once it has passed).
days_left() {
  local end
  end="$(date -j -u -f '%Y-%m-%dT%H:%M:%SZ' "$1" +%s 2>/dev/null)" || { echo -1; return; }
  echo $(( (end - $(date +%s)) / 86400 ))
}

if [ -n "$refresh_days" ]; then
  [ -n "$EXPIRES" ] || { echo "Nothing installed by this script yet; run it once by hand."; exit 0; }
  left="$(days_left "$EXPIRES")"
  if [ "$left" -gt "$refresh_days" ]; then
    echo "Install expires $EXPIRES ($left days left); nothing to do."
    exit 0
  fi
  echo "Install expires $EXPIRES ($left days left); refreshing."
fi

# --- Tools
if ! { command -v xcodebuild >/dev/null && xcode-select -p 2>/dev/null | grep -q Xcode.app; }; then die "Xcode is needed: install it from the Mac App Store, open it once, then run
       sudo xcode-select -s /Applications/Xcode.app"; fi
command -v xcodegen >/dev/null || die "XcodeGen is needed: brew install xcodegen"
command -v jq >/dev/null || die "jq is needed (built into macOS 15 and later): brew install jq"

# --- Team ID: the teams of the Apple IDs signed in to Xcode → Settings → Accounts
say "Signing team"
teams="$(defaults export com.apple.dt.Xcode - 2>/dev/null \
  | plutil -extract IDEProvisioningTeamByIdentifier json -o - - 2>/dev/null \
  | jq -r '[.[][]] | unique_by(.teamID)[] | "\(.teamID)\t\(.teamName)"' 2>/dev/null || true)"
if [ -z "$TEAM" ]; then
  count="$(printf '%s' "$teams" | grep -c . || true)"
  if [ "$count" -eq 0 ]; then
    [ -n "$refresh_days" ] && die "no Apple ID in Xcode"
    note "Xcode isn't signed in to an Apple ID yet. A free one is enough."
    note "Xcode → Settings → Accounts → + → Apple ID. Opening Xcode now."
    open -a Xcode || true
    die "sign in, then run this again"
  elif [ "$count" -eq 1 ]; then
    TEAM="$(printf '%s' "$teams" | cut -f1)"
  else
    interactive || die "more than one team in Xcode; set TEAM=<Team ID>"
    note "Xcode has more than one team. Which one signs the app?"
    PS3="    Team number: "
    IFS=$'\n'; select line in $(printf '%s\n' "$teams" | tr '\t' ' '); do
      [ -n "$line" ] && { TEAM="${line%% *}"; break; }
    done; unset IFS
  fi
fi
team_name="$(printf '%s\n' "$teams" | awk -F'\t' -v t="$TEAM" '$1 == t { print $2 }')"
note "$TEAM ${team_name:+($team_name)}"
# A free team can't register app.sbcoach.SBCoach (it belongs to someone else), so each team
# gets its own ID. Changing it later installs a second copy of the app, with its own data.
BUNDLE_ID="${BUNDLE_ID:-app.sbcoach.SBCoach.$(printf '%s' "$TEAM" | tr '[:upper:]' '[:lower:]')}"
note "Bundle ID $BUNDLE_ID"

# --- iPhone
say "iPhone"
list_devices() {
  xcrun devicectl list devices --json-output "$work/devices.json" >/dev/null 2>&1 || return 1
  jq -r '.result.devices[]
    | select(.hardwareProperties.reality == "physical" and .hardwareProperties.platform == "iOS")
    | "\(.hardwareProperties.udid)\t\(.deviceProperties.name)\t\(.connectionProperties.pairingState)\t\(.connectionProperties.tunnelState)"' \
    "$work/devices.json"
}
devices="$(list_devices || true)"
if [ -n "$DEVICE" ] && ! printf '%s\n' "$devices" | cut -f1 | grep -qx "$DEVICE"; then
  [ -n "$env_device" ] && die "iPhone $DEVICE is not known to this Mac; plug it in and unlock it"
  DEVICE=""   # the saved iPhone is gone; pick again
fi
while [ -z "$DEVICE" ]; do
  count="$(printf '%s' "$devices" | grep -c . || true)"
  if [ "$count" -eq 1 ]; then
    DEVICE="$(printf '%s' "$devices" | cut -f1)"
  elif [ "$count" -gt 1 ]; then
    interactive || die "more than one iPhone; set DEVICE=<UDID>"
    note "More than one iPhone. Which one?"
    PS3="    iPhone number: "
    IFS=$'\n'; select line in $(printf '%s\n' "$devices" | cut -f1,2 | tr '\t' ' '); do
      [ -n "$line" ] && { DEVICE="${line%% *}"; break; }
    done; unset IFS
  else
    [ -n "$refresh_days" ] && { echo "No iPhone in reach; will try again tomorrow."; exit 0; }
    interactive || die "no iPhone found; connect it with a USB cable and unlock it"
    note "No iPhone found. Connect it with a USB cable and unlock it."
    wait_enter
    devices="$(list_devices || true)"
  fi
done
device_field() { printf '%s\n' "$devices" | awk -F'\t' -v d="$DEVICE" -v f="$1" '$1 == d { print $f }'; }
note "$(device_field 2) ($DEVICE)"

# Pairing: the phone asks "Trust This Computer?" once.
for attempt in 1 2 3 4 5; do
  [ "$(device_field 3)" = "paired" ] && break
  [ -n "$refresh_days" ] && die "the iPhone is no longer paired; run this script by hand"
  [ "$attempt" -eq 5 ] && die "could not pair with the iPhone"
  note "Pairing. Unlock the iPhone; when it asks \"Trust This Computer?\", tap Trust and enter the passcode."
  if xcrun devicectl manage pair --device "$DEVICE" >/dev/null 2>&1; then
    devices="$(list_devices || true)"
  else
    note "Pairing didn't go through (the iPhone was locked, or Trust wasn't tapped)."
    interactive || die "could not pair with the iPhone"
    wait_enter
    devices="$(list_devices || true)"
  fi
done

details() {
  xcrun devicectl device info details --device "$DEVICE" --timeout 30 --json-output "$work/details.json" >/dev/null 2>&1 \
    && jq -r ".result.deviceProperties.$1 // empty" "$work/details.json"
}
os="$(details osVersionNumber || true)"
if [ -z "$os" ]; then
  [ -n "$refresh_days" ] && { echo "iPhone not in reach; will try again tomorrow."; exit 0; }
  die "can't reach the iPhone. Unlock it, keep it on USB (or the same Wi-Fi), and run this again"
fi
note "iOS $os"
[ "${os%%.*}" -ge 17 ] || die "installing from the command line needs iOS 17 or later; on iOS $os, use Xcode's Run
       button instead (doc/device-and-app-store-zh-tw.md §1.4)"

# Developer Mode: only the phone can turn it on.
if [ "$(details developerModeStatus || true)" != "enabled" ]; then
  [ -n "$refresh_days" ] && die "Developer Mode is off on the iPhone; run this script by hand"
  say "Developer Mode is off on the iPhone"
  note "On the iPhone: Settings → Privacy & Security → Developer Mode → On → Restart."
  note "After the restart, unlock it and tap Turn On, then enter the passcode."
  note "No Developer Mode item? Unplug the iPhone, plug it back in, and reopen Settings."
  note "Waiting for it (checks every 5 seconds)..."
  interactive || die "Developer Mode is off"
  until [ "$(details developerModeStatus || true)" = "enabled" ]; do sleep 5; done
  note "Developer Mode is on."
fi

# --- Build and sign
say "Building (a few minutes the first time)"
# A free team's profile lasts 7 days. Drop this app's cached profiles so Xcode fetches one that
# runs a full 7 days from now, instead of reusing one that is about to run out.
for profile in "$HOME/Library/Developer/Xcode/UserData/Provisioning Profiles/"*.mobileprovision \
               "$HOME/Library/MobileDevice/Provisioning Profiles/"*.mobileprovision; do
  [ -f "$profile" ] || continue
  appid="$(security cms -D -i "$profile" 2>/dev/null \
    | plutil -extract Entitlements.application-identifier raw -o - - 2>/dev/null || true)"
  [ "$appid" = "$TEAM.$BUNDLE_ID" ] && rm -f "$profile"
done
make -C "$repo" project >/dev/null
xcodebuild build -quiet -project "$repo/SBCoach.xcodeproj" -scheme SBCoach -configuration Debug \
  -destination "platform=iOS,id=$DEVICE" -derivedDataPath "$derived" -allowProvisioningUpdates \
  DEVELOPMENT_TEAM="$TEAM" CODE_SIGN_STYLE=Automatic PRODUCT_BUNDLE_IDENTIFIER="$BUNDLE_ID" \
  >"$work/build.log" 2>&1 || {
    grep -E 'error:' "$work/build.log" | sort -u | head -20 >&2
    if grep -q 'Failed to register bundle identifier\|is not available' "$work/build.log"; then
      note "Someone else already uses $BUNDLE_ID. Pick your own, for example:" >&2
      note "  BUNDLE_ID=app.sbcoach.SBCoach.$(id -un) $0" >&2
    fi
    if grep -q 'maximum number of apps\|maximum App ID limit' "$work/build.log"; then
      note "A free Apple ID can have 3 of its own apps on a phone, and 10 App IDs a week. Delete" >&2
      note "another app you installed from Xcode, or wait a few days." >&2
    fi
    die "build failed"
  }
EXPIRES="$(security cms -D -i "$app/embedded.mobileprovision" 2>/dev/null \
  | plutil -extract ExpirationDate raw -o - - 2>/dev/null || true)"

# --- Install and open
say "Installing"
xcrun devicectl device install app --device "$DEVICE" "$app" >"$work/install.log" 2>&1 \
  || { cat "$work/install.log" >&2; die "install failed"; }
save_config

say "Opening SBCoach"
launch() { xcrun devicectl device process launch --device "$DEVICE" "$BUNDLE_ID" >"$work/launch.log" 2>&1; }
if ! launch; then
  if grep -q 'explicitly trusted\|invalid code signature' "$work/launch.log" && [ -z "$refresh_days" ]; then
    note "Installed. The first time, the iPhone has to trust your Apple ID:"
    note "Settings → General → VPN & Device Management → ${team_name:-your Apple ID} → Trust."
    note "Waiting for it (tries again every 5 seconds)..."
    if interactive; then
      until launch; do sleep 5; done
    else
      note "Then open SBCoach from the home screen."
    fi
  elif [ -n "$refresh_days" ]; then
    note "Installed; it opens next time you tap it (the iPhone is probably locked)."
  else
    cat "$work/launch.log" >&2
    die "installed, but it didn't open"
  fi
fi

say "Done"
if [ -n "$EXPIRES" ]; then
  note "This install works until $(date -j -u -f '%Y-%m-%dT%H:%M:%SZ' "$EXPIRES" '+%Y-%m-%d %H:%M UTC' 2>/dev/null || echo "$EXPIRES")."
  if [ ! -f "$agent_plist" ] && [ -z "$refresh_days" ]; then
    note "Run this again before then to restart the clock (your data in the app stays), or let"
    note "the Mac do it: $0 --auto-refresh on"
  fi
fi
