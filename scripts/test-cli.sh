#!/usr/bin/env bash
# Smoke test for the sbcoach-analyze command-line tool (macOS and Linux).
# Writes a recording like the app's (calibration line + 10 columns), runs the tool on it,
# and checks the drill verdicts, the push check and the error paths.
#
# Usage: scripts/test-cli.sh   (from anywhere; builds the tool first)
set -euo pipefail

cd "$(dirname "$0")/../Packages/SBCoachKit"
swift build --product sbcoach-analyze ${SCRATCH_PATH:+--scratch-path "$SCRATCH_PATH"}
bin="$(swift build --show-bin-path ${SCRATCH_PATH:+--scratch-path "$SCRATCH_PATH"})/sbcoach-analyze"

work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

# Same script as the app's SimulatedMotion.ride: level for 2 s, then S-turns of ±13° every 2 s
# while turning at 40°/s, for 30 s at 100 Hz. Phone flat, face up: level gravity is (0, 0, -1),
# leaning onto the toes rotates it around +y.
ride="$work/2026-01-01_120000_B6_no-pushes.csv"
awk 'BEGIN {
  pi = atan2(0, -1); d = pi / 180
  printf "# calibration 0.000000,0.000000,-1.000000,0.000000,1.000000,0.000000\n"
  print "t,gx,gy,gz,rx,ry,rz,ax,ay,az"
  for (i = 0; i < 3000; i++) {
    t = i / 100
    s = (t < 2) ? 0 : sin((t - 2) * pi / 2)
    r = (13 * s + 0.3 * sin(t * 37)) * d
    gx = -sin(r); gz = -cos(r)
    w = 40 * s * d                       # yaw rate in rad/s; the up vector is -gravity
    printf "%.5f,%.5f,0.00000,%.5f,%.5f,0.00000,%.5f,0,0,0\n", t, gx, gz, gx * w, gz * w
  }
}' > "$ride"

failures=0
check() {  # check <description> <expected text> <command...>
  local what="$1" expected="$2"; shift 2
  local out status=0
  out="$("$@" 2>&1)" || status=$?
  if grep -qF -- "$expected" <<<"$out"; then
    echo "ok   $what"
  else
    echo "FAIL $what: expected \"$expected\" (exit $status)"
    sed 's/^/     | /' <<<"$out"
    failures=$((failures + 1))
  fi
}

check "S-turns pass B6"                    "B6: score 100 · PASSED"   "$bin" "$ride" --lesson B6
check "no pushes pass B11"                 "· PASSED"                 "$bin" "$ride" --lesson B11
check "push detector finds none"           "  none"                   "$bin" "$ride" --lesson B11
check "S-turns fail the balance drill"     "A2: score"                "$bin" "$ride" --lesson A2
check "...as not passed"                   "not passed"               "$bin" "$ride" --lesson A2
check "edge segments are listed"           "toe"                      "$bin" "$ride" --lesson B4 --board regular
check "pocket mount skips pushes"          "skipped: in a pocket"     "$bin" "$ride" --mount pocket
check "push study reads labelled files"    "no pushes, none found:           1/1 (100 %)"  "$bin" --pushes "$ride"
check "usage without a file"               "usage: sbcoach-analyze"   "$bin"

# Error paths: exit codes matter to scripts that call the tool.
grep -v '^# calibration' "$ride" > "$work/no-calibration.csv"
set +e
"$bin" > /dev/null 2>&1;                         [ $? -eq 2 ] || { echo "FAIL usage should exit 2"; failures=$((failures + 1)); }
"$bin" "$work/no-calibration.csv" > "$work/out" 2>&1; status=$?
set -e
if [ $status -eq 1 ] && grep -q "no '# calibration' line" "$work/out"; then
  echo "ok   a file without calibration exits 1 with a message"
else
  echo "FAIL a file without calibration: exit $status"; cat "$work/out"; failures=$((failures + 1))
fi

if [ $failures -gt 0 ]; then
  echo "$failures check(s) failed"
  exit 1
fi
echo "sbcoach-analyze: all checks passed"
