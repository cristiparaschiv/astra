#!/bin/bash
# Shell smoke test in the dev VM: starts the shell from the working tree, then checks that it loads without
# QML errors, that its data services answer, and that every surface and layout opens and closes without
# errors. Shell-only state (layout, dock, ~/.config/astra) is backed up and restored.
# Usage (from the Mac): tools/test/shell-smoke.sh
set -euo pipefail
root="$(cd "$(dirname "$0")/../.." && pwd)"
host="${ASTRA_DEV_HOST:-astra-dev}"
"$root/tools/dev/shell-sync.sh" --start >/dev/null
ssh -o ControlPath=none "$host" 'bash -s' <<'REMOTE'
set -uo pipefail
export XDG_RUNTIME_DIR=/run/user/1000 WAYLAND_DISPLAY=wayland-1 DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/1000/bus
q() { qs -p "$HOME/astra/shell/shell.qml" ipc call astra "$@"; }
pass=0; fail=0
ok()  { echo "  ok   $*"; pass=$((pass+1)); }
bad() { echo "  FAIL $*"; fail=$((fail+1)); }
# QML problems in the journal since a point in time (known, unrelated noise filtered out)
errors() { journalctl --user -u astra-dev-shell --no-pager -o cat --since "@$1" \
    | grep -E 'ERROR|WARN|TypeError|ReferenceError|is not defined|Cannot ' \
    | grep -v -E 'bluez|host portal|owned by another|qt\.svg' || true; }
# (qt.svg: flaws inside icon-theme artwork, e.g. an undefined gradient in a WhiteSur icon - not shell code)

backup=$(mktemp -d); cp -a ~/.config/astra/. "$backup/"
trap 'cp -a "$backup/." ~/.config/astra/; rm -rf "$backup"' EXIT
start=$(date +%s)
sleep 6

echo "== Startup"
e=$(errors "$start"); [ -z "$e" ] && ok "no QML errors at startup" || { bad "QML errors at startup:"; echo "$e" | sed 's/^/       /'; }

echo "== Services answer"
s=$(q status 2>&1);           [[ "$s" == net=* ]]                 && ok "status: ${s:0:70}" || bad "status: $s"
n=$(q apps 2>&1 | grep -oE '^[0-9]+' | head -1); [ "${n:-0}" -gt 5 ] && ok "apps: $n" || bad "apps: ${n:-none}"
r=$(q search firefox 2>&1);   grep -qi firefox <<<"$r"            && ok "search finds Firefox" || bad "search firefox: $r"
d=$(q dock 2>&1);             grep -q 'pinned: [a-z]' <<<"$d"     && ok "dock:${d#*|}" || bad "dock: $d"
t=$(q currentTheme 2>&1);     [ -n "$t" ]                         && ok "theme: $t" || bad "no theme"

echo "== Surfaces open and close"
for p in launcher quicksettings notifications appearance; do
    t0=$(date +%s); q toggle "$p"; sleep 0.8; q toggle "$p"; sleep 0.4
    e=$(errors "$t0"); [ -z "$e" ] && ok "$p" || { bad "$p:"; echo "$e" | sed 's/^/       /'; }
done
t0=$(date +%s); q welcome; sleep 0.8
for step in 1 2 3 4; do q welcomeStep "$step"; sleep 0.4; done
q welcome; sleep 0.4
e=$(errors "$t0"); [ -z "$e" ] && ok "welcome (all steps)" || { bad "welcome:"; echo "$e" | sed 's/^/       /'; }

echo "== Layouts"
layout=$(python3 -c 'import json,os; print(json.load(open(os.path.expanduser("~/.config/astra/layout.json"))).get("layout","astra"))' 2>/dev/null || echo astra)
for l in astra mac windows; do
    t0=$(date +%s); q layout "$l"; sleep 1.2
    e=$(errors "$t0"); [ -z "$e" ] && ok "layout $l" || { bad "layout $l:"; echo "$e" | sed 's/^/       /'; }
done
q layout "$layout"; sleep 0.5

echo "== Whole run"
e=$(errors "$start"); [ -z "$e" ] && ok "no QML errors during the run" || bad "errors during the run (see above)"
echo "passed: $pass, failed: $fail"
[ "$fail" -eq 0 ]
REMOTE
