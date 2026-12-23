#!/usr/bin/env bash
# Rosa's NotchBar-style Home (qi/yemi/notchhome/NotchHome.qml; docs/ISLAND-DASHBOARD.md): it loads, and
# step 1's top row is there: the Home tab (selected, with its name), the reveal arrow and an empty body;
# step 2's smart reveal works: Settings and Stats hide at rest, come out one by one (nearest the arrow
# first) when the cursor is near, tuck back in when it leaves, a click on the arrow pins them out, and
# closing the dashboard resets it. (The battery pill only shows on a machine with a battery.) Also checks that
# rosa's dashboard is patched to use it.
#   bash quickshell/tests/qml/notchhome.sh        exit 0 = pass
set -u
here="$(cd "$(dirname "$0")" && pwd)"
qs_root="$here/../.."
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
mkdir -p "$tmp/qi/yemi"
cp -r "$qs_root/qi/yemi/notchhome" "$tmp/qi/yemi/notchhome"

cat > "$tmp/shell.qml" <<'QML'
import QtQuick
import Quickshell
import "qi/yemi/notchhome"
ShellRoot {
    FloatingWindow {
        implicitWidth: 860; implicitHeight: 400
        NotchHome { id: home; anchors.fill: parent }
    }
    function find(item, name) {
        if (!item) return null;
        if (item.objectName === name) return item;
        var kids = item.children || [];
        for (var i = 0; i < kids.length; i++) { var f = find(kids[i], name); if (f) return f; }
        return null;
    }
    function texts(item, out) {
        if (!item) return out;
        if (typeof item.text === "string") out.push(item.text);
        var kids = item.children || [];
        for (var i = 0; i < kids.length; i++) texts(kids[i], out);
        return out;
    }
    property var bad: []
    property int phase: 0
    function slotShown(n) { var x = find(home, n + "Slot"); return !!x && x.shown === true; }
    Timer {
        id: step; interval: 900; running: true; repeat: true
        onTriggered: {
            if (phase === 0) {
                ["notchTabs", "notchTabHome", "notchChecks", "notchBattery", "notchSettings", "notchStats", "notchReveal",
                 "notchNearZone", "notchBody"].forEach(function (n) { if (!find(home, n)) bad.push("missing " + n); });
                if (texts(find(home, "notchTabHome"), []).indexOf("Home") < 0) bad.push("Home tab has no name");
                if (home.activeTab !== "home") bad.push("Home is not selected");
                var body = find(home, "notchBody");
                if (!body || body.children.length !== 0) bad.push("body is not empty yet");
                // At rest: Settings and Stats tucked behind the arrow.
                if (slotShown("notchSettings") || slotShown("notchStats")) bad.push("hidden buttons show at rest");
                // Cursor near: they come out, Settings (nearest the arrow) first.
                home.near = true;
                phase = 1; step.interval = 60;
            } else if (phase === 1) {
                // ~60 ms in: Settings out, Stats not yet (one by one).
                if (!(slotShown("notchSettings") && !slotShown("notchStats"))) bad.push("not one by one: settings=" + slotShown("notchSettings") + " stats=" + slotShown("notchStats") + " level=" + home.revealLevel);
                phase = 2; step.interval = 600;
            } else if (phase === 2) {
                if (!slotShown("notchSettings") || !slotShown("notchStats")) bad.push("not all out when near");
                if (Math.abs(find(home, "notchReveal").glyphRotation - 180) > 0.1) bad.push("arrow did not turn");
                // Cursor gone: they tuck back in. Then the arrow pins them out.
                home.near = false;
                phase = 3;
            } else if (phase === 3) {
                if (slotShown("notchSettings") || slotShown("notchStats")) bad.push("did not tuck back in");
                find(home, "notchReveal").activated();
                phase = 4;
            } else if (phase === 4) {
                if (!home.pinned || !slotShown("notchSettings") || !slotShown("notchStats")) bad.push("arrow click did not pin them out");
                // Closing the dashboard (the page hides) resets it.
                home.visible = false; home.visible = true;
                if (home.pinned || home.revealLevel !== 0) bad.push("closing did not reset the reveal: pinned=" + home.pinned + " near=" + home.near + " level=" + home.revealLevel);
                // ...and the reveal still works after a close.
                home.near = true;
                phase = 5; step.interval = 600;
            } else if (phase === 5) {
                if (!slotShown("notchSettings") || !slotShown("notchStats")) bad.push("reveal broken after a close");
                console.log("RESULT NOTCHHOME " + (bad.length ? "bad " + bad.join("; ") : "ok"));
                Qt.quit();
            }
        }
    }
}
QML
log="$(cd "$tmp" && QT_QPA_PLATFORM=offscreen timeout 30 quickshell -p "$tmp/shell.qml" 2>&1 | sed -E 's/\x1b\[[0-9;]*m//g')"
errors="$(printf '%s\n' "$log" | grep -E 'is not a type|ReferenceError|TypeError|is not defined|Type .* unavailable|failed to load|Unable to assign|Cannot assign' || true)"
if [ -n "$errors" ]; then printf '%s\n' "$errors"; echo "DONE bad=1 (load errors)"; exit 1; fi
if ! printf '%s\n' "$log" | grep -q 'RESULT NOTCHHOME ok'; then
    printf '%s\n' "$log" | grep 'RESULT NOTCHHOME' || printf '%s\n' "$log" | tail -15
    echo "DONE bad=1"; exit 1
fi
dash="$qs_root/qi/rosa/overlays/IslandDashboard.qml"
for want in 'NotchHome.NotchHome' 'QsSingletons.Flags.islandDashboard ? notchHome:overview' 'attachedNotch:QsSingletons.Flags.islandDashboard ||'; do
    grep -qF "$want" "$dash" || { echo "rosa dashboard is not patched: missing $want (run qi/tools/qi-yemi.py)"; echo "DONE bad=1"; exit 1; }
done
# Regression (2026-12-23): a second `visible:` on rosa's floating buttons made the whole dashboard fail
# to load ("Property value set multiple times"), which took the Mac style down. One binding only.
nav="$(awk '/id:navigation$/{f=1} f&&/HoverHandler/{exit} f' "$dash" | grep -c 'visible:' || true)"
[ "$nav" = "1" ] || { echo "rosa's navigation item sets visible $nav times (must be 1)"; echo "DONE bad=1"; exit 1; }
echo "DONE bad=0"
