#!/usr/bin/env bash
# The resting island (qi/yemi/notchrest; owner, 2026-12-26): the four clocks (two-tone by default, day, tiles,
# light) with the battery on the right, normal / low / charging, and none on a machine without a battery. It is the battery on a resting island and
# the bar's date and time; everything else the island shows is tested in notchshow.sh. Checks rosa's pill shows it (patch rosarestface). SHOT=<dir> saves a sheet.
#   bash quickshell/tests/qml/notchrest.sh        exit 0 = pass
set -u
here="$(cd "$(dirname "$0")" && pwd)"
qs_root="$(cd "$here/../.." && pwd)"
tmp="$(mktemp -d)"
. "$(dirname "$0")/throwaway-home.inc"
trap 'rm -rf "${tmp:?}"' EXIT
cp -a "$qs_root/." "$tmp/"
cat > "$tmp/shell.qml" <<'QML'
import QtQuick
import Quickshell
import Quickshell.Widgets
import "qi/yemi/notchrest" as NRx
ShellRoot {
    id: root
    readonly property var looks: ["twotone", "day", "tiles", "light"]
    readonly property var batts: [[78, false], [12, false], [64, true]]
    FloatingWindow {
        implicitWidth: 760; implicitHeight: 250; color: "#0b0c0e"
        Grid { id: sheet; columns: 3; spacing: 10; padding: 10
            Repeater { model: 12
                Rectangle { required property int index
                    readonly property string lk: root.looks[Math.floor(index / 3)]
                    readonly property var b: root.batts[index % 3]
                    width: 230; height: 36; radius: 18; color: "#1f2621"
                    NRx.RestFace { objectName: "face-" + parent.lk + "-" + (index % 3); anchors.centerIn: parent; look: parent.lk
                        now: new Date(2026, 11, 26, 14, 32); pct: parent.b[0]; charging: parent.b[1]; hasBattery: true } } }
            Rectangle { width: 230; height: 36; radius: 18; color: "#1f2621"
                NRx.RestFace { id: smartFace; objectName: "face-smart"; anchors.centerIn: parent; look: "twotone"; now: new Date(2026, 11, 26, 9, 5)
                    hasBattery: true; smart: true; pct: 74; charging: false } }
            Rectangle { width: 230; height: 36; radius: 18; color: "#1f2621"
                NRx.RestFace { id: noBatt; objectName: "face-nobattery"; anchors.centerIn: parent; look: "twotone"; now: new Date(2026, 11, 26, 9, 5); hasBattery: false } }
        }
    }
    function find(item, name) { if (!item) return null; if (item.objectName === name) return item; var k = item.children || []; for (var i = 0; i < k.length; i++) { var x = find(k[i], name); if (x) return x } return null }
    function texts(item, out) { if (!item) return out; if (item.text !== undefined && item.visible !== false && item.text !== "") out.push(String(item.text)); var k = item.children || []; for (var i = 0; i < k.length; i++) texts(k[i], out); return out }
    property var bad: []
    Timer { interval: 1500; running: true; onTriggered: {
        var t = texts(find(sheet, "face-twotone-0"), []).join("|");
        if (t.indexOf("14|:|32") < 0 || t.indexOf("78") < 0 || t.indexOf("78%") >= 0) bad.push("two-tone (the level inside, no %) " + t);
        if (texts(find(sheet, "face-day-0"), []).join("|").indexOf("Sat 26") < 0) bad.push("day: no day");
        if (texts(find(sheet, "face-light-0"), []).join("|").indexOf("2:32|PM") < 0) bad.push("light: not 12-hour");
        if (texts(find(sheet, "face-tiles-0"), []).filter(x => /^\d$/.test(x)).join("") !== "1432") bad.push("tiles digits");
        if (String(find(find(sheet, "face-twotone-1"), "restBattery").fillColor) !== "#ff6b6b") bad.push("low not red");
        if (!find(find(sheet, "face-twotone-2"), "restBolt").visible) bad.push("no bolt while charging");
        if (find(find(sheet, "face-twotone-0"), "restBolt").visible) bad.push("a bolt on battery");
        if (find(noBatt, "restBattery").visible) bad.push("a battery shows without one");
        if (find(smartFace, "restBattery").visible) bad.push("smart battery shows without a reason");
        smartFace.pct = 69;          // past the 70 mark: it pops up
        if (!find(smartFace, "restBattery").visible) bad.push("smart battery did not pop up past a tens mark");
        var w1 = find(sheet, "face-twotone-0").implicitWidth, w2 = noBatt.implicitWidth;
        if (!(w1 > w2 + 30)) bad.push("the battery does not widen the face: " + w1 + " vs " + w2);
        var d = Quickshell.env("SHOT"); if (d) sheet.grabToImage(r => r.saveToFile(d + "/rest.png"))
    } }
    Timer { interval: 2700; running: true; onTriggered: { console.log("RESULT NOTCHREST " + (root.bad.length ? root.bad.join("; ") : "ok")); Qt.quit() } }
}
QML
log="$(cd "$tmp" && QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=rhi QSG_RHI_BACKEND=opengl QT_OPENGL=es2 timeout 40 quickshell -p "$tmp/shell.qml" 2>&1 | sed -E 's/\x1b\[[0-9;]*m//g')"
errors="$(printf '%s\n' "$log" | grep -E 'notchrest/' | grep -E 'is not a type|ReferenceError|TypeError|is not defined|unavailable|Unable to assign|Cannot' || true)"
fail=0
if [ -n "$errors" ]; then printf 'errors:\n%s\n' "$errors" | head; fail=1; fi
printf '%s\n' "$log" | grep -q 'RESULT NOTCHREST ok' || { printf '%s\n' "$log" | grep 'RESULT NOTCHREST' || printf '%s\n' "$log" | tail -20; fail=1; }
p="$qs_root/qi/rosa/overlays/IslandPill.qml"
grep -qF 'YEMI-Shell: resting face' "$p" && grep -qF 'pill.restShown ? restFace.implicitWidth' "$p" && grep -qF 'NotchRest.RestFace' "$p" \
  && grep -qF 'pill.musicShown ? pill.faceRoom' "$p" && ! grep -qF 'MusicFace' "$p" \
  && ! grep -qE 'ChargeFace|TimerFace|chargeShown|timerShown' "$p" && grep -qF 'designed: win.showKind !== ""' "$qs_root/qi/rosa/overlays/IslandWindow.qml" \
  && grep -qF 'win.hub.kind !== "media" || win.besideMusic)' "$qs_root/qi/rosa/overlays/IslandWindow.qml" && grep -qF 'const goes=hub.tapGoes()' "$qs_root/qi/rosa/overlays/IslandWindow.qml" \
  && grep -qF 'Timers.anyRunning && root.timerAside)' "$qs_root/qi/rosa/overlays/Island.qml" \
  && grep -qF 'NotchTune.NotchTune {' "$qs_root/qi/rosa/overlays/IslandWindow.qml" \
  || { echo "rosa's pill is not patched for the resting face (run qi/tools/qi-yemi.py)"; fail=1; }
[ "$fail" = 0 ] && echo "PASS notchrest" || { echo "FAIL notchrest"; exit 1; }
