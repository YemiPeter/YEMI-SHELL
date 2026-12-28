#!/usr/bin/env bash
# The island's power displays (owner, 2026-12-24; qi/yemi/notchpower/, services/PowerAlerts.qml):
# plugging in and full show the split notch with the owner's bar battery; low battery warns at 20, 10
# and 5 %, once each, and 5 % holds until plugged in (or hidden for a minute). Runs a real Quickshell on
# a copy of the shell with a pretend battery (PowerAlerts' own fake), and checks rosa is patched.
#   bash quickshell/tests/qml/notchpower.sh     exit 0 = pass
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
import "services" as QsServices
import "qi/yemi/notchpower" as N
ShellRoot {
    FloatingWindow {
        implicitWidth: 560; implicitHeight: 120
        N.PowerStrip { id: strip; width: 202; height: 37 }
        N.LowCard { id: card; y: 50; width: 300; height: 60 }
    }
    function find(item, name) {
        if (!item) return null;
        if (item.objectName === name) return item;
        var kids = item.children || [];
        for (var i = 0; i < kids.length; i++) { var f = find(kids[i], name); if (f) return f; }
        return null;
    }
    property var got: []
    Connections {
        target: QsServices.PowerAlerts
        function onWarn(step) { got.push("warn" + step) }
        function onPlugChanged(p) { got.push(p ? "plug" : "unplug") }
        function onFullyCharged() { got.push("full") }
    }
    property int phase: 0
    property var bad: []
    Timer {
        id: tick; interval: 3600; running: true; repeat: true
        onTriggered: {
            var A = QsServices.PowerAlerts;
            if (phase === 0) {
                got = [];                                        // the real battery may be low and have warned already
                strip.active = true;                             // the strip already up (the unplug)
                A.fake(64, 0);
                if (A.step !== 0 || A.critical) bad.push("64% warns");
                A.fake(64, 1);                                   // plugged in
                strip.active = true;                             // (already showing: the pill must still pour)
                if (find(strip, "notchPowerPct").text !== "64%") bad.push("strip shows " + find(strip, "notchPowerPct").text);
                if (!find(strip, "notchPowerBattery").expanded) bad.push("plugging in did not pour the liquid pill");
                A.fake(100, 1);                                  // full: the still battery, no pour
                if (find(strip, "notchPowerBattery").expanded) bad.push("full played the plug-in pour");
                A.fake(18, 0);                                   // unplugged, low: 20 %
                A.fake(16, 0);                                   // still the 20 % step: no second warning
                if (find(card, "notchLowSub").text.indexOf("plug in soon") < 0) bad.push("20% card says " + find(card, "notchLowSub").text);
                if (find(card, "notchLowSaver").visible) bad.push("20% card has a Saver key");
                A.fake(9, 0);                                    // 10 %
                if (!find(card, "notchLowSaver").visible) bad.push("10% card has no Saver key");
                A.fake(12, 0);                                   // back up a step without plugging in: no warning
                A.fake(9, 0);
                A.fake(4, 0);                                    // 5 %
                if (!A.critical) bad.push("5% does not hold the card");
                if (find(card, "notchLowTitle").text !== "Battery critical") bad.push("5% card title " + find(card, "notchLowTitle").text);
                A.hideAwhile();
                if (A.critical) bad.push("hiding did not let the island go");
                A.fake(4, 1);                                    // plugged in: starts over
                if (A.warned !== 0 || A.hidden) bad.push("plugging in did not start the warnings over");
                A.fake(18, 0);
                phase = 1; tick.interval = 200;
            } else {
                var want = "unplug,plug,full,unplug,warn20,warn10,warn5,plug,unplug,warn20";
                // the first "unplug" only happens when the laptop was really plugged in as the test began
                // (the pretend battery starts unplugged); on battery it is not there, so compare without it
                var gotS = got.join(","), wantS = want;
                if (gotS.indexOf("unplug") !== 0 && wantS.indexOf("unplug,") === 0) wantS = wantS.slice("unplug,".length);
                if (gotS !== wantS) bad.push("events " + gotS + " (want " + wantS + ")");
                console.log("RESULT NOTCHPOWER " + (bad.length ? "bad " + bad.join("; ") : "ok"));
                Qt.quit();
            }
        }
    }
}
QML
log="$(cd "$tmp" && QT_QPA_PLATFORM=offscreen timeout 40 quickshell -p "$tmp/shell.qml" 2>&1 | sed -E 's/\x1b\[[0-9;]*m//g')"
errors="$(printf '%s\n' "$log" | grep -E 'notchpower|PowerAlerts' | grep -E 'is not a type|ReferenceError|TypeError|is not defined|unavailable|Unable to assign|Cannot assign' || true)"
if [ -n "$errors" ]; then printf '%s\n' "$errors"; echo "DONE bad=1 (load errors)"; exit 1; fi
if ! printf '%s\n' "$log" | grep -q 'RESULT NOTCHPOWER ok'; then
    printf '%s\n' "$log" | grep 'RESULT NOTCHPOWER' || printf '%s\n' "$log" | tail -15
    echo "DONE bad=1"; exit 1
fi
o="$qs_root/qi/rosa/overlays"
grep -qF "'power','low' /* YEMI-Shell: power */" "$qs_root/qi/island-shelf/ActivityData.qml" \
  && grep -qF 'win.hub.kind === "low" && QsSvc.PowerAlerts.critical' "$o/IslandWindow.qml" \
  && grep -qF 'NotchPower.LowCard' "$o/IslandBody.qml" && grep -qF 'NotchPower.PowerStrip' "$o/IslandPill.qml" \
  && grep -qF 'target: QsSvc.PowerAlerts' "$o/IslandSources.qml" && grep -qF 'QsSvc.PowerAlerts.critical && !QsSvc.BarSpeech.quiet("low")) // YEMI-Shell' "$o/Island.qml" \
  && [ ! -e "$o/cards/PowerCard.qml" ] && ! grep -qF 'src.warnedLow' "$o/IslandSources.qml" \
  || { echo "power displays: a rosa patch is missing (qi-yemi.py rosapower*)"; echo "DONE bad=1"; exit 1; }
echo "DONE bad=0"
