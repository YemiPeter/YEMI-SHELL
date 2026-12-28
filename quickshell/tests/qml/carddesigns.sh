#!/usr/bin/env bash
# The edit key in the open island's corner and the row of layouts it opens (qi/yemi/notchdesign; owner, 2026-12-26),
# against stand-in settings: the key is hidden on a card with one design; a tap opens the row and makes the island taller,
# the one in use lit; a pick writes that card's setting, no other, and the row stays; a second tap closes it, and so do a
# page change and closing the island. Also checks the island places both. SHOT=<dir> saves both states.
#   bash quickshell/tests/qml/carddesigns.sh        exit 0 = pass
set -u
here="$(cd "$(dirname "$0")" && pwd)"
qs_root="$(cd "$here/../.." && pwd)"
tmp="$(mktemp -d)"
. "$(dirname "$0")/throwaway-home.inc"
trap 'rm -rf "${tmp:?}"' EXIT
mkdir -p "$tmp/qi/yemi"
cp -r "$qs_root/qi/yemi/notchdesign" "$tmp/qi/yemi/"
cp -r "$here/fakes/singletons" "$tmp/singletons"
cat > "$tmp/shell.qml" <<'QML'
import QtQuick
import Quickshell
import "singletons" as QsS
import "qi/yemi/notchdesign" as ND
ShellRoot {
    id: root
    FloatingWindow {
        implicitWidth: 420; implicitHeight: 90; color: "#17181b"
        Rectangle { id: shot; width: 420; height: 90; color: "#17181b"
            ND.DesignRow { id: b; x: 16; y: 16; width: 388; height: implicitHeight; page: 0; still: true }
            ND.DesignKey { id: k; row: b; x: 390 - 14 * b.t; y: 4 + 14 * b.t } }
    }
    function find(item, name) {
        if (item.objectName === name) return item;
        var kids = item.children || [];
        for (var i = 0; i < kids.length; i++) { var x = find(kids[i], name); if (x) return x; }
        return null;
    }
    function tap(item) { if (!item || !item.enabled) return; for (var i = 0; i < item.data.length; i++) if (String(item.data[i]).indexOf("TapHandler") >= 0) { item.data[i].tapped(null, Qt.LeftButton); return } }
    function save(n) { var s = Quickshell.env("SHOT"); if (s) shot.grabToImage(r => r.saveToFile(s + "/design-" + n + ".png")) }
    property var bad: []
    property int step: 0
    property var steps: [
        () => { if (k.visible) bad.push("the key shows on Home"); b.page = 13; b.kind = "power" },
        () => { if (k.visible) bad.push("the key shows on a card with one design"); b.kind = "wifi" },
        () => { if (!k.visible) bad.push("no key on Wi-Fi"); if (b.visible || b.extra !== 0) bad.push("the row shows before a tap"); save("closed") },
        () => tap(k),   // a step later: the picture is taken a moment after it is asked for
        () => { if (!b.open || !b.visible || b.extra !== 42) bad.push("the tap did not open the row: " + b.extra);
                if (!find(b, "design-radar").on || find(b, "design-glow").on) bad.push("Radar is not the lit one"); save("open") },
        () => tap(find(b, "design-glow")),
        () => { if (QsS.Flags.islandWifiLook !== "glow") bad.push("Glow was not saved: " + QsS.Flags.islandWifiLook);
                if (QsS.Flags.islandBluetoothLook !== "device") bad.push("another card changed");
                if (!b.open || !find(b, "design-glow").on) bad.push("Glow is not lit, or the row closed on a pick"); tap(k) },
        () => { if (b.open || b.extra !== 0) bad.push("a second tap did not close it"); b.open = true; b.kind = "bluetooth" },
        () => { if (b.open) bad.push("stays open on another card"); if (!find(b, "design-tiles")) bad.push("Bluetooth has no Tiles"); b.open = true; b.shown = false },
        () => { if (b.open || k.visible) bad.push("stays when the island closes");
                console.log("RESULT CARDDESIGNS " + (bad.length ? bad.join("; ") : "ok")); Qt.quit() }
    ]
    Timer { interval: 350; running: true; repeat: true; onTriggered: { var s = root.step++; if (s < root.steps.length) root.steps[s]() } }
}
QML
log="$(cd "$tmp" && QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=rhi QSG_RHI_BACKEND=opengl QT_OPENGL=es2 timeout 40 quickshell -p "$tmp/shell.qml" 2>&1 | sed -E 's/\x1b\[[0-9;]*m//g')"
fail=0
errors="$(printf '%s\n' "$log" | grep -E 'notchdesign/' | grep -E 'is not a type|ReferenceError|TypeError|is not defined|unavailable|Unable to assign|Cannot assign|non-existent|loop' || true)"
if [ -n "$errors" ]; then printf 'errors:\n%s\n' "$errors" | head; fail=1; fi
printf '%s\n' "$log" | grep -q 'RESULT CARDDESIGNS ok' || { printf '%s\n' "$log" | grep 'RESULT CARDDESIGNS' || printf '%s\n' "$log" | tail -20; fail=1; }
d="$qs_root/qi/rosa/overlays/IslandDashboard.qml"
grep -qF 'NotchDesign.DesignRow {' "$d" && grep -qF 'NotchDesign.DesignKey {' "$d" && grep -qF 'panel.bodyHeight + designRow.extra' "$d" \
  || { echo "the island does not place the edit key and its row (run qi/tools/qi-yemi.py)"; fail=1; }
[ "$fail" = 0 ] && echo "PASS carddesigns" || { echo "FAIL carddesigns"; exit 1; }
