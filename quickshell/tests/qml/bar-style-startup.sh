#!/usr/bin/env bash
# Runs the REAL singletons/Flags.qml with a flags.json that says
# barStyle "island" and records every value shell.qml's style choice takes
# from the first moment. Strict mode means the pill must never be chosen at
# start-up in island style, not even for an instant.
#   bash quickshell/tests/qml/bar-style-startup.sh     exit 0 = pass
set -u
here="$(cd "$(dirname "$0")" && pwd)"
qs_root="$here/../.."
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
. "$(dirname "$0")/throwaway-home.inc"
mkdir -p "$tmp/singletons" "$tmp/modules/island/lib" "$tmp/state/quickshell"
cp "$qs_root/singletons/Flags.qml" "$qs_root/singletons/flagsfile.js" "$tmp/singletons/"
echo "singleton Flags 1.0 Flags.qml" > "$tmp/singletons/qmldir"
cp "$qs_root/modules/island/lib/style.js" "$tmp/modules/island/lib/"
printf '{ "schemaVersion": 1, "barStyle": "island" }\n' > "$tmp/state/quickshell/flags.json"
# The same expression shell.qml uses for its bar style.
expr="$(grep -oE 'readonly property string barStyle: .*' "$qs_root/shell.qml" | sed 's/readonly property string barStyle: //')"
cat > "$tmp/shell.qml" <<QML
import QtQuick
import Quickshell
import "singletons" as QsSingletons
import "modules/island/lib/style.js" as Style
ShellRoot {
    id: root
    readonly property string barStyle: $expr
    property var seen: []
    onBarStyleChanged: seen = seen.concat([barStyle])
    Component.onCompleted: seen = [barStyle].concat(seen)
    Timer {
        interval: 1500; running: true
        onTriggered: {
            var bad = root.seen.indexOf("pill") >= 0 || root.barStyle !== "island";
            console.log("RESULT " + (bad ? "FAIL" : "PASS") + " style values at start-up: " + JSON.stringify(root.seen));
            Qt.quit();
        }
    }
}
QML
out="$(cd "$tmp" && XDG_STATE_HOME="$tmp/state" timeout 20 quickshell -p "$tmp/shell.qml" 2>&1 | sed -E 's/\x1b\[[0-9;]*m//g' | grep -E "RESULT" | sed 's/^.*RESULT //')"
printf '%s\n' "$out"
printf '%s\n' "$out" | grep -q '^PASS' && { echo "DONE bad=0"; exit 0; }
echo "DONE bad=1"; exit 1
