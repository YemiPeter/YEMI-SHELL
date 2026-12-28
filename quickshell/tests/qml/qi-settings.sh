#!/usr/bin/env bash
# Opens Quickintosh's Settings window (quickshell/qi-settings.qml, its own Quickshell instance)
# off-screen with a throwaway home and state folder, and checks over IPC:
#  - exactly the pages YEMI-Shell shows with the single island are listed (qi/tools/qi-yemi.py SETTINGS_PAGES and
#    yemi/settingspages/barisland.js);
#  - every page loads, with nothing failing in the log (missing types, files or pictures);
#  - the backend starts, and refuses a Hyprland change while answering a read-only query;
#  - in the Quickintosh desktop style (flags.json barStyle) the backend allows changes.
#   bash quickshell/tests/qml/qi-settings.sh        exit 0 = pass
set -u
plugin="${XDG_DATA_HOME:-$HOME/.local/share}/yemi-shell/lib/qt-6/qml"   # read before HOME is a throwaway
here="$(cd "$(dirname "$0")" && pwd)"
qs_root="$here/../.."
tmp="$(mktemp -d)"
qs_pid=""
cleanup() { [ -n "$qs_pid" ] && kill "$qs_pid" 2>/dev/null; rm -rf "$tmp"; }
trap cleanup EXIT
cp -r "$qs_root/qi" "$tmp/qi"
cp "$qs_root/qi-settings.qml" "$tmp/qi-settings.qml"
# the shell's shared look parts (Settings look A, 2026-12-26)
cp -r "$qs_root/look" "$tmp/look"
cp -r "$here/fakes/singletons" "$tmp/singletons"
cp -r "$here/fakes/services" "$tmp/services"
mkdir -p "$tmp/modules/pill"
cp -r "$qs_root/modules/island" "$tmp/modules/island"
cp -r "$here/fakes/pill-singletons" "$tmp/modules/pill/Singletons"
mkdir -p "$tmp/home" "$tmp/state"
root="$tmp/qi-settings.qml"
expected="about appearance bar-island bluetooth desktop-style focus island-animations island-calls island-cards island-designs island-material island-popups island-position island-resting island-shape island-size notifications sound sound-advanced weather wifi"

(cd "$tmp" && HOME="$tmp/home" XDG_CONFIG_HOME="$tmp/home/.config" XDG_STATE_HOME="$tmp/state" XDG_CACHE_HOME="$tmp/cache" \
    QML_IMPORT_PATH="$plugin" QT_QPA_PLATFORM=offscreen \
    timeout 60 quickshell -p "$root" > "$tmp/log.txt" 2>&1) &
qs_pid=$!
call() { quickshell -p "$root" ipc call settingsWindow "$@" 2>/dev/null; }
state=""
for _ in $(seq 1 40); do
    state="$(call state)"
    case "$state" in *'"pages"'*) break ;; esac
    sleep 0.25
done
fail=0
pages="$(printf '%s' "$state" | python3 -c 'import json,sys; print(" ".join(sorted(json.load(sys.stdin)["pages"])))' 2>/dev/null)"
if [ "$pages" != "$expected" ]; then echo "pages: got [$pages], want [$expected]"; fail=1; fi
for page in $expected; do
    call navigate "$page" >/dev/null
    sleep 0.35
    s="$(call state)"
    printf '%s' "$s" | python3 -c '
import json,sys
s=json.load(sys.stdin); want=sys.argv[1]
ok=s["page"]==want and s["loaded"] and not s["loadError"]
sys.exit(0 if ok else 1)' "$page" || { echo "page $page did not load: $s"; fail=1; }
done
kill "$qs_pid" 2>/dev/null; wait "$qs_pid" 2>/dev/null; qs_pid=""

# The backend on its own: refuses a Hyprland change, answers a read-only query.
reply="$(printf '%s\n' '{"kind":"action","name":"runtime","args":{},"token":1}' '{"kind":"query","name":"system","token":2}' \
    | (cat; sleep 2) | HOME="$tmp/home" XDG_STATE_HOME="$tmp/state" python3 "$tmp/qi/settingsapp/backend.py" --worker 2>&1)"
printf '%s' "$reply" | grep -q '"token": 1, "name": "runtime", "message": "Switch to the Quickintosh desktop style to change this setting."' \
    || { echo "backend did not refuse a Hyprland change: $reply"; fail=1; }
printf '%s' "$reply" | grep -q '"token": 2, "name": "system", "kind": "query"' || { echo "backend query failed: $reply"; fail=1; }
# In the Quickintosh desktop style everything is allowed, like upstream (a harmless action:
# clearing the app-usage file in the throwaway state folder).
mkdir -p "$tmp/state/quickshell"; printf '{"barStyle":"quickintosh"}' > "$tmp/state/quickshell/flags.json"
reply="$(printf '%s\n' '{"kind":"action","name":"usage-clear","args":{},"token":3}' \
    | (cat; sleep 2) | HOME="$tmp/home" XDG_STATE_HOME="$tmp/state" python3 "$tmp/qi/settingsapp/backend.py" --worker 2>&1)"
printf '%s' "$reply" | grep -q '"type": "result", "token": 3, "name": "usage-clear"' \
    || { echo "backend refused an action in the Quickintosh style: $reply"; fail=1; }

log="$(sed -E 's/\x1b\[[0-9;]*m//g' "$tmp/log.txt")"
bad="$(printf '%s\n' "$log" | grep -E 'is not a type|ReferenceError|TypeError|Cannot open|is not defined|Type .* unavailable|failed to load|Unable to assign|Failed to load|not installed|Expected token' || true)"
if [ -n "$bad" ]; then printf '%s\n' "$bad" | head -20; fail=$((fail + $(printf '%s\n' "$bad" | wc -l))); fi
echo "DONE bad=$fail"
[ "$fail" -eq 0 ]
