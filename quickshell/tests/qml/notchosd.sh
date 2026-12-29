#!/usr/bin/env bash
# The island's volume and brightness displays (owner, 2026-12-24; qi/yemi/notchosd/): a change from the
# keys shows on the island (closed: the bot moves it, notchlevel.sh; held open: D, the steps); a change made on the island brings out E (the side pill).
# Runs a real Quickshell on a copy of the shell: rosa's Feedback with the origin patch, the strip, the
# pill's face, and the patches in rosa's files.
#   bash quickshell/tests/qml/notchosd.sh     exit 0 = pass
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
import qs.qi.rosa.services
import "services" as QsServices
import "qi/yemi/notchosd" as O
ShellRoot {
    FloatingWindow {
        implicitWidth: 400; implicitHeight: 260
        O.StepStrip { id: strip; width: 320; height: 50 }
        O.SidePillFace { id: face; x: 340; value: 0.5 }
    }
    function find(item, name) {
        if (!item) return null;
        if (item.objectName === name) return item;
        var kids = item.children || [];
        for (var i = 0; i < kids.length; i++) { var f = find(kids[i], name); if (f) return f; }
        return null;
    }
    Timer {
        interval: 1800; running: true
        onTriggered: {
            var bad = [];
            var V = QsServices.VolumeOrigin;
            // a change from the keys: the island strip (Feedback pulses), not the side pill
            var pulse = Feedback.pulse, side = V.sidePulse;
            Feedback.flash("x", 0.625, true, "62%", false, "sink");
            if (Feedback.pulse !== pulse + 1 || V.sidePulse !== side) bad.push("a key change did not go to the island strip");
            if (find(strip, "notchOsdValue").text !== "63%") bad.push("strip shows " + find(strip, "notchOsdValue").text);
            var lit = 0, steps = find(strip, "notchOsdSteps");
            for (var i = 0; i < steps.children.length; i++) if (steps.children[i].on) lit++;
            if (lit !== 9) bad.push("lit steps " + lit);   // 63 % of 14
            // a change made on the island: the side pill, the island strip left alone
            V.island("sink");
            pulse = Feedback.pulse; side = V.sidePulse;
            Feedback.flash("x", 0.3, true, "30%", false, "sink");
            if (Feedback.pulse !== pulse || V.sidePulse !== side + 1 || V.sideValue !== 0.3) bad.push("an island change did not go to the side pill");
            // brightness touched on the island does not hide a volume key press
            V.island("light");
            pulse = Feedback.pulse;
            Feedback.flash("x", 0.5, true, "50%", false, "sink");
            if (Feedback.pulse !== pulse + 1) bad.push("a volume key press was taken for the island's brightness change");
            // muted
            Feedback.flash("x", 0.5, true, "Muted", true, "sink");
            if (find(strip, "notchOsdValue").text !== "Muted") bad.push("muted strip shows " + find(strip, "notchOsdValue").text);
            face.value = 0.64;
            if (find(face, "notchSidePillValue").text !== "64%") bad.push("pill shows " + find(face, "notchSidePillValue").text);
            face.muted = true;
            if (find(face, "notchSidePillValue").text !== "Off") bad.push("muted pill shows " + find(face, "notchSidePillValue").text);
            console.log("RESULT NOTCHOSD " + (bad.length ? "bad " + bad.join("; ") : "ok"));
            Qt.quit();
        }
    }
}
QML
log="$(cd "$tmp" && QT_QPA_PLATFORM=offscreen timeout 40 quickshell -p "$tmp/shell.qml" 2>&1 | sed -E 's/\x1b\[[0-9;]*m//g')"
errors="$(printf '%s\n' "$log" | grep -E 'notchosd|VolumeOrigin|Feedback.qml' | grep -E 'is not a type|ReferenceError|TypeError|is not defined|unavailable|Unable to assign|Cannot assign' || true)"
if [ -n "$errors" ]; then printf '%s\n' "$errors"; echo "DONE bad=1 (load errors)"; exit 1; fi
if ! printf '%s\n' "$log" | grep -q 'RESULT NOTCHOSD ok'; then
    printf '%s\n' "$log" | grep 'RESULT NOTCHOSD' || printf '%s\n' "$log" | tail -15
    echo "DONE bad=1"; exit 1
fi
grep -qF 'NotchOsd.StepStrip' "$qs_root/qi/rosa/overlays/IslandBody.qml" \
  && grep -qF 'win.wideKind === "osd" ? 240' "$qs_root/qi/rosa/overlays/IslandWindow.qml" \
  && grep -qF 'on: win.hub.flashKind === "osd"' "$qs_root/qi/rosa/overlays/IslandWindow.qml" && ! grep -qE 'islandPillSteps|id: (fill|waveMark|miniMeter)$' "$qs_root/qi/rosa/overlays/IslandPill.qml" \
  && [ ! -e "$qs_root/qi/rosa/overlays/cards/OsdCard.qml" ] && [ ! -e "$qs_root/qi/rosa/overlays/IslandWave.qml" ] \
  && grep -qF "'jarvis','osd' /* YEMI-Shell: osd strip */" "$qs_root/qi/island-shelf/ActivityData.qml" \
  && grep -qF 'QsSvc.VolumeOrigin.fromIsland' "$qs_root/qi/rosa/services/Feedback.qml" \
  && grep -qF 'NotchOsd.SidePill { enabled: root.osdActive }' "$qs_root/qi/RosaIntegration.qml" \
  && grep -qF 'QsServices.VolumeOrigin.island("sink")' "$qs_root/qi/yemi/notchmusic/NotchMusic.qml" \
  && grep -qF 'namespace = "yemi-side-pill"' "$qs_root/../hypr/modules/shell-layers.lua" \
  || { echo "volume displays: a patch or rule is missing (qi-yemi.py rosaosd*, shell-layers.lua)"; echo "DONE bad=1"; exit 1; }
echo "DONE bad=0"
