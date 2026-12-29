#!/usr/bin/env bash
# When the battery speaks, and what the island says then (services/PowerAlerts.qml, qi/yemi/notchpower/): plugged in, unplugged, full;
# half, then low at 20, 10 and 5 %, once each, and 5 % holds until plugged in (or hidden for a minute).
# A real Quickshell on a copy of the shell with a pretend battery (PowerAlerts' own fake). How it looks: tests/qml/notchflip.sh.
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
import "singletons" as QsSingletons
ShellRoot {
    function says(kind, want) { var m = QsServices.PowerAlerts.message(kind), got = [m.title, m.sub, m.value].join(" | "); if (got !== want) bad.push(got + ", not " + want) }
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
                A.fake(64, 0);
                if (A.step !== 0 || A.critical) bad.push("64% warns");
                A.fake(64, 1);                                   // plugged in
                says("power", "Charging | Full in 54 min | 64%");
                A.fake(100, 1); says("power", "Fully Charged | You can unplug | 100%");
                A.fake(18, 0);                                   // unplugged, low: 20 %
                A.fake(16, 0);                                   // still the 20 % step: no second warning
                says("low", "Low Battery | Plug in soon | 16%");
                A.fake(9, 0);                                    // 10 %
                A.fake(12, 0);                                   // back up a step without plugging in: no warning
                A.fake(9, 0);
                A.fake(4, 0);                                    // 5 %
                if (!A.critical) bad.push("5% does not stay");
                says("low", "Low Battery | Plug in now | 4%");
                A.hideAwhile();
                if (A.critical) bad.push("hiding did not let the island go");
                A.fake(4, 1);                                    // plugged in: starts over
                if (A.warned !== 0 || A.hidden) bad.push("plugging in did not start the warnings over");
                A.fake(18, 0);
                A.fake(60, 1); A.fake(60, 0);                    // 60 %, and down to the half
                says("power", " |  | 60%");                      // the charger out: only the percentage
                A.fake(50, 0); says("low", "Half Battery | 2 h 30 min left | 50%");
                if (A.critical || A.low) bad.push("50% counts as low");
                A.fake(44, 0); A.fake(44, 1); A.fake(44, 0);     // out again below it: no news
                QsSingletons.Flags.batteryLevels = [80, 5];      // others picked in Settings: 20 % says nothing now, 80 % is long past
                A.fake(18, 0);
                phase = 1; tick.interval = 200;
            } else {
                var want = "unplug,plug,full,unplug,warn20,warn10,warn5,plug,unplug,warn20,plug,unplug,warn50,plug,unplug";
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
  && grep -qF 'NotchFlip.FlipMessage' "$o/IslandWindow.qml" && ! grep -qF 'NotchPower.' "$o/IslandBody.qml" && ! grep -qE 'NotchPower\.|powerStrip' "$o/IslandPill.qml" \
  && grep -qF 'target: QsSvc.PowerAlerts' "$o/IslandSources.qml" && grep -qF 'QsSvc.PowerAlerts.critical && (root.flashKind' "$o/Island.qml" \
  && [ ! -e "$o/cards/PowerCard.qml" ] && ! grep -qF 'src.warnedLow' "$o/IslandSources.qml" \
  || { echo "power displays: a rosa patch is missing (qi-yemi.py rosapower*, rosaflip*)"; echo "DONE bad=1"; exit 1; }
echo "DONE bad=0"
