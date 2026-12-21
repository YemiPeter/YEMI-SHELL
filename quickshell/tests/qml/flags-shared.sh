#!/usr/bin/env bash
# flags.json is shared by two processes (the shell and the Settings window). When the other one
# writes it, this one re-reads it and must not write its own copy back: that dropped keys it did
# not know and put old values back (2026-12-21: the owner's idle settings kept reverting).
# Real singletons/Flags.qml in a real Quickshell, throwaway state folder.
#   bash quickshell/tests/qml/flags-shared.sh        exit 0 = pass
set -u
here="$(cd "$(dirname "$0")" && pwd)"
qs_root="$here/../.."
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
mkdir -p "$tmp/singletons" "$tmp/state/quickshell" "$tmp/home"
cp "$qs_root/singletons/Flags.qml" "$tmp/singletons/"
printf 'singleton Flags 1.0 Flags.qml\n' > "$tmp/singletons/qmldir"
cat > "$tmp/shell.qml" <<'QML'
import QtQuick
import Quickshell
import "singletons"
ShellRoot {
    Item {
        // the singleton is made on first use: make it now, like the shell does at start
        Component.onCompleted: console.log("start glance=" + Flags.idleGlance)
        Timer { interval: 1500; running: true; onTriggered: {
            // the other process writes in place (as FileView does): a key this one does not know,
            // and a changed value
            Quickshell.execDetached(["sh", "-c", "python3 -c 'import json,sys; d=json.load(open(sys.argv[1])); d[\"zzzFromOther\"]=1; d[\"idleGlance\"]=True; s=json.dumps(d); open(sys.argv[1],\"w\").write(s)' \"$XDG_STATE_HOME/quickshell/flags.json\""])
        } }
        Timer { interval: 4500; running: true; onTriggered: {
            Quickshell.execDetached(["sh", "-c", "grep -q zzzFromOther \"$XDG_STATE_HOME/quickshell/flags.json\" && echo KEPT > \"$XDG_STATE_HOME/result\" || echo DROPPED > \"$XDG_STATE_HOME/result\""]);
            console.log("RESULT FLAGS glance=" + Flags.idleGlance);
        } }
        Timer { interval: 5500; running: true; onTriggered: Qt.quit() }
    }
}
QML
# start from a file with idleGlance off
printf '{"schemaVersion": 1, "idleGlance": false}\n' > "$tmp/state/quickshell/flags.json"
log="$(cd "$tmp" && HOME="$tmp/home" XDG_STATE_HOME="$tmp/state" QT_QPA_PLATFORM=offscreen timeout 30 quickshell -p "$tmp/shell.qml" 2>&1 | sed -E 's/\x1b\[[0-9;]*m//g')"
res="$(cat "$tmp/state/result" 2>/dev/null)"
glance="$(printf '%s\n' "$log" | grep -o 'RESULT FLAGS glance=[a-z]*' | cut -d= -f2)"
echo "other process's key: ${res:-none}; re-read value: ${glance:-none}"
if [ "$res" = "KEPT" ] && [ "$glance" = "true" ]; then echo "DONE bad=0"; else printf '%s\n' "$log" | grep -E 'ERROR|WARN' | head -5; echo "DONE bad=1"; exit 1; fi
