#!/bin/bash
# Single-point measurement in a fresh isolated profile.
#
# Usage:
#   scripts/probe.sh NAME WAIT_SECONDS [XPI ...]
#
# Env:
#   FIREFOX_BIN  (default /Applications/Firefox.app/Contents/MacOS/firefox)
#   PROBE_ROOT   (default <repo>/.work, gitignored)
#
# Each child process is measured with `footprint -p PID` (phys_footprint) after
# WAIT_SECONDS. Results are appended to $PROBE_ROOT/results.csv.
set -u
. "$(dirname "$0")/lib.sh"

name="$1"; wait_s="$2"; shift 2

launch_isolated "$name" "$@"
pid=$LAUNCHED_PID
base=$LAUNCHED_PROFILE

sleep "$wait_s"

echo "== $name (firefox pid=$pid, wait=${wait_s}s) =="
total=0
for c in $(child_pids "$pid"); do
  mb="$(footprint_mb "$c")"
  tag="$(tail_tag "$c")"
  echo "child $c ${mb}MB tail='$tag'"
  echo "$name,$wait_s,$c,${mb},$tag" >> "$PROBE_ROOT/results.csv"
  total=$((total + ${mb:-0}))
done
echo "TOTAL_CHILDREN_MB=$total"
loaded_addons "$base/profile"

cleanup_instance "$pid"
exit 0
