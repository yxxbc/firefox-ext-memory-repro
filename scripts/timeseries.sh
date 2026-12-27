#!/bin/bash
# Repeated memory samples in a fresh isolated profile (leak vs. steady-state).
#
# Usage:
#   scripts/timeseries.sh NAME "20 40 60 90 120" [XPI ...]
#
# Writes one CSV per run: $PROBE_ROOT/timeseries-NAME.csv
# Columns: time_s,child_pid,footprint_mb,tag
set -u
. "$(dirname "$0")/lib.sh"

name="$1"; intervals="$2"; shift 2

launch_isolated "$name" "$@"
pid=$LAUNCHED_PID
base=$LAUNCHED_PROFILE
out="$PROBE_ROOT/timeseries-$name.csv"
echo "time_s,child_pid,footprint_mb,tag" > "$out"

prev=0
for t in $intervals; do
  step=$((t - prev))
  [ "$step" -gt 0 ] && sleep "$step"
  prev=$t

  total=0
  echo "--- t=${t}s (firefox pid=$pid) ---"
  for c in $(child_pids "$pid"); do
    mb="$(footprint_mb "$c")"
    tag="$(tail_tag "$c")"
    echo "$t,$c,${mb},$tag" >> "$out"
    total=$((total + ${mb:-0}))
    [ "${mb:-0}" -ge 60 ] && echo "  child $c ${mb}MB tail='$tag'"
  done
  echo "  TOTAL_CHILDREN_MB=$total"
done

# annotate the end of the CSV so the run is self-describing
loaded_addons "$base/profile"
cleanup_instance "$pid"
exit 0
