#!/usr/bin/env bash
# Runs the REAL services/Brightness.qml and checks it reads the backlight:
# no QML errors, and (on a machine with a backlight) `level` matches sysfs.
# Read-only: it never sets the brightness.
#   bash quickshell/tests/qml/brightness-read.sh     exit 0 = pass
set -u
here="$(cd "$(dirname "$0")" && pwd)"
qs_root="$here/../.."
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
. "$(dirname "$0")/throwaway-home.inc"
mkdir -p "$tmp/services"
cp "$qs_root"/services/{Brightness.qml,brightness.js} "$tmp/services/"
echo "singleton Brightness 1.0 Brightness.qml" > "$tmp/services/qmldir"
dev="$(ls /sys/class/backlight/ 2>/dev/null | head -1)"
want="none"
if [ -n "$dev" ]; then
    want="$(python3 -c "print(round($(cat /sys/class/backlight/$dev/brightness)/$(cat /sys/class/backlight/$dev/max_brightness), 3))")"
fi
cat > "$tmp/shell.qml" <<QML
import QtQuick
import Quickshell
import "services"
ShellRoot {
    // Singletons are created on first use: start it now so discovery runs.
    Component.onCompleted: Brightness.level
    Timer {
        interval: 3000; running: true
        onTriggered: {
            var want = "$want";
            var has = Brightness.backlightDevice.length > 0;
            var ok = want === "none" ? !has : (has && Math.abs(Brightness.level - Number(want)) < 0.01);
            console.log("RESULT " + (ok ? "PASS" : "FAIL") + " level read from sysfs: " + (has ? Brightness.level : "none") + " (expected " + want + ")");
            Qt.quit();
        }
    }
}
QML
log="$(cd "$tmp" && timeout 20 quickshell -p "$tmp/shell.qml" 2>&1 | sed -E 's/\x1b\[[0-9;]*m//g')"
errs="$(printf '%s\n' "$log" | grep -E 'ReferenceError|TypeError|is not defined' || true)"
printf '%s\n' "$log" | grep -E "RESULT" | sed 's/^.*RESULT //'
[ -n "$errs" ] && { printf 'QML errors:\n%s\n' "$errs" | head -5; echo "DONE bad=1"; exit 1; }
printf '%s\n' "$log" | grep -q 'RESULT PASS' && { echo "DONE bad=0"; exit 0; }
echo "DONE bad=1"; exit 1
