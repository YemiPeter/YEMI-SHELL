#!/usr/bin/env bash
# Runs the REAL qi/rosa/services/Keyboard.qml on pretend caps-lock lights (a throwaway folder in place of
# /sys/class/leds): reads a light that turns on, goes quiet when its keyboard is pulled out (it used to log a failed read
# three times a second for ever), and finds the one plugged in after it.
#   bash quickshell/tests/qml/capslights.sh     exit 0 = pass      (KEYBOARD=<file> tries another version)
set -u
here="$(cd "$(dirname "$0")" && pwd)"
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
. "$(dirname "$0")/throwaway-home.inc"
mkdir -p "$tmp/services" "$tmp/leds/input4::capslock"
echo 0 > "$tmp/leds/input4::capslock/brightness"
sed "s#/sys/class/leds#$tmp/leds#" "${KEYBOARD:-$here/../../qi/rosa/services/Keyboard.qml}" > "$tmp/services/Keyboard.qml"
echo "singleton Keyboard 1.0 Keyboard.qml" > "$tmp/services/qmldir"
cat > "$tmp/shell.qml" <<QML
import QtQuick
import Quickshell
import "services"
ShellRoot {
    id: r
    property var seen: []
    function sh(c) { Quickshell.execDetached(["sh", "-c", "cd '$tmp/leds' && " + c]) }
    Component.onCompleted: seen = [Keyboard.caps]
    Timer { interval: 1000; running: true; onTriggered: r.sh("echo 1 > input4::capslock/brightness") }
    Timer { interval: 2000; running: true; onTriggered: { r.seen.push(Keyboard.caps)
        r.sh("rm -r input4::capslock; mkdir input29::capslock; echo 0 > input29::capslock/brightness") } }
    Timer { interval: 3000; running: true; onTriggered: r.seen.push(Keyboard.caps) }
    Timer { interval: 5000; running: true; onTriggered: r.sh("echo 1 > input29::capslock/brightness") }
    Timer { interval: 6000; running: true; onTriggered: { r.seen.push(Keyboard.caps); console.log("SEEN " + JSON.stringify(r.seen)); Qt.quit() } }
}
QML
log="$(cd "$tmp" && timeout 20 quickshell -p "$tmp/shell.qml" 2>&1 | sed -E 's/\x1b\[[0-9;]*m//g')"
bad=0
check() { if [ "$2" = 1 ]; then echo "PASS $1"; else echo "FAIL $1"; bad=1; fi; }
seen="$(printf '%s\n' "$log" | sed -n 's/^.*SEEN //p')"; fails="$(printf '%s\n' "$log" | grep -c 'capslock/brightness')"
check "off, on, off when pulled out, on with the next keyboard ($seen)" "$([ "$seen" = '[false,true,false,true]' ] && echo 1)"
check "a light that is gone is not read again and again ($fails failed reads)" "$([ "$fails" -le 2 ] && echo 1)"
check "no QML errors" "$(printf '%s\n' "$log" | grep -qE 'ReferenceError|TypeError|is not defined' || echo 1)"
echo "DONE bad=$bad"; exit $bad
