#!/usr/bin/env bash
# Loads the island dock's shelf (not its window, so nothing shows on screen)
# with three apps and checks the hover wave: the icon under the pointer is the
# biggest, and with magnification off every icon stays at its normal size.
#   bash quickshell/tests/qml/dock-load.sh        exit 0 = pass
set -u
here="$(cd "$(dirname "$0")" && pwd)"
qs_root="$here/../.."
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
. "$(dirname "$0")/throwaway-home.inc"
mkdir -p "$tmp/modules"
cp -r "$qs_root/modules/island" "$tmp/modules/island"
cp -r "$here/fakes/." "$tmp/"
cat > "$tmp/shell.qml" <<'QML'
import QtQuick
import Quickshell
import "modules/island/dock"
import "singletons" as FakeS
ShellRoot {
    property int bad: 0
    function check(name, got, want) {
        var ok = got === want;
        console.log("RESULT " + (ok ? "PASS " : "FAIL ") + name + (ok ? "" : " -> " + JSON.stringify(got) + " (expected " + JSON.stringify(want) + ")"));
        if (!ok) bad++;
    }
    property var host: Item {
        width: 800; height: 160
        DockShelf {
            id: shelf
            anchors.fill: parent
            items: [
                { appId: "a", pinned: true, running: false, windows: 0, focused: false, icon: "" },
                { appId: "b", pinned: true, running: true, windows: 1, focused: true, icon: "" },
                { appId: "c", pinned: false, running: true, windows: 2, focused: false, icon: "" }
            ]
        }
    }
    Component.onCompleted: {
        FakeS.Flags.islandDockMagnify = true;
        shelf.pointerX = shelf.centerOf(1);
        check("icon under the pointer is the biggest", shelf.scaleAt(1) > shelf.scaleAt(0) && shelf.scaleAt(1) > shelf.scaleAt(2), true);
        check("neighbours grow less than the pointed icon", shelf.scaleAt(0) > 1 || shelf.scaleAt(2) > 1, true);
        shelf.pointerX = -1;
        check("no pointer: all normal size", shelf.scaleAt(0) === 1 && shelf.scaleAt(1) === 1 && shelf.scaleAt(2) === 1, true);
        FakeS.Flags.islandDockMagnify = false;
        shelf.pointerX = shelf.centerOf(1);
        check("magnification off: all normal size", shelf.scaleAt(1), 1);
        check("divider before the first unpinned app", shelf.dividerBefore(2) && !shelf.dividerBefore(1) && !shelf.dividerBefore(0), true);
        console.log("RESULT DONE bad=" + bad);
        Qt.quit();
    }
}
QML
log="$(cd "$tmp" && timeout 20 quickshell -p "$tmp/shell.qml" 2>&1 | sed -E 's/\x1b\[[0-9;]*m//g')"
errs="$(printf '%s\n' "$log" | grep -E 'is not a type|ReferenceError|TypeError|is not defined|Type .* unavailable|Unable to assign|Failed to load' || true)"
printf '%s\n' "$log" | grep -E "RESULT" | sed 's/^.*RESULT //'
[ -n "$errs" ] && { printf 'QML errors:\n%s\n' "$errs" | head -20; exit 1; }
printf '%s\n' "$log" | grep -q 'RESULT DONE bad=0'
