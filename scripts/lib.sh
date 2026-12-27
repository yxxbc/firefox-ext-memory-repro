#!/bin/bash
# Shared helpers for isolated-profile Firefox memory probes.
# macOS only: relies on /usr/bin/footprint (phys_footprint), not RSS.

: "${FIREFOX_BIN:=/Applications/Firefox.app/Contents/MacOS/firefox}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
: "${PROBE_ROOT:=$REPO_ROOT/.work}"

write_userjs() {
  local profile="$1"
  mkdir -p "$profile/extensions"
  cat > "$profile/user.js" <<'EOF'
user_pref("extensions.autoDisableScopes", 0);
user_pref("extensions.enabledScopes", 15);
user_pref("extensions.update.enabled", false);
user_pref("extensions.getAddons.cache.enabled", false);
user_pref("browser.startup.page", 0);
user_pref("browser.startup.homepage", "about:blank");
user_pref("browser.newtabpage.enabled", false);
user_pref("browser.aboutwelcome.enabled", false);
user_pref("app.update.auto", false);
user_pref("app.update.enabled", false);
user_pref("datareporting.policy.dataSubmissionEnabled", false);
user_pref("datareporting.healthreport.uploadEnabled", false);
user_pref("toolkit.telemetry.enabled", false);
user_pref("browser.shell.checkDefaultBrowser", false);
user_pref("browser.discovery.enabled", false);
user_pref("browser.tabs.warnOnClose", false);
user_pref("app.feedback.survey.enabled", false);
user_pref("extensions.webextensions.remote", true);
EOF
}

# footprint -p PID -> phys_footprint in MB (integer, unit-aware)
footprint_mb() {
  footprint -p "$1" 2>/dev/null | awk '/phys_footprint:/{
    v = $2; u = $3;
    if (u == "GB") v = v * 1024;
    else if (u == "KB") v = v / 1024;
    else if (u == "B") v = v / 1048576;
    printf "%.0f", v; exit
  }'
}

child_pids() {
  ps -axo pid=,ppid= | awk -v p="$1" '$2 == p { print $1 }'
}

# Firefox content/utility processes end their argv with "<machname> <n> <type>"
tail_tag() {
  ps -ww -p "$1" -o args= 2>/dev/null | sed -n 's/.*machname\.[0-9]* //p' | cut -c1-14
}

cleanup_instance() {
  local pid="$1" kids c
  [ -z "$pid" ] && return 0
  kids="$(child_pids "$pid")"
  kill "$pid" 2>/dev/null
  for c in $kids; do kill "$c" 2>/dev/null; done
  wait "$pid" 2>/dev/null || true
}

# launch_isolated NAME [XPI...] -> sets LAUNCHED_PID and LAUNCHED_PROFILE globals
launch_isolated() {
  local name="$1"; shift
  local base="$PROBE_ROOT/$name" x
  rm -rf "$base"
  mkdir -p "$base/profile/extensions"
  write_userjs "$base/profile"
  for x in "$@"; do
    cp "$x" "$base/profile/extensions/$(basename "$x")"
  done
  "$FIREFOX_BIN" --headless --no-remote --profile "$base/profile" > "$base/firefox.log" 2>&1 &
  LAUNCHED_PID=$!
  LAUNCHED_PROFILE="$base"
}

loaded_addons() {
  local profile="$1"
  [ -f "$profile/extensions.json" ] || return 0
  python3 - "$profile/extensions.json" <<'PY'
import json, sys
d = json.load(open(sys.argv[1]))
builtin = {
    'formautofill@mozilla.org', 'ipp-activator@mozilla.com', 'newtab@mozilla.org',
    'pictureinpicture@mozilla.org', 'addons-search-detection@mozilla.com',
    'webcompat@mozilla.org',
}
names = []
for a in d.get('addons', []):
    if a.get('type') == 'extension' and a.get('id') not in builtin:
        names.append((a.get('defaultLocale') or {}).get('name') or a.get('id'))
print('third-party loaded (%d): %s' % (len(names), ', '.join(names)))
PY
}
