#!/usr/bin/env bash
# The low battery safety net and tap (owner, 2026-12-25; services/PowerAlerts.qml, patch rosalowtap): a 10 %
# warning left alone turns power saver on (when it is not on already) (here with a pretend battery and a short wait, so it only says it
# "would": the real power mode is never touched); once the owner chose (tapped Saver) it stays out; plugging
# in or a 20 % warning starts nothing; overSaver() asks the card whether a tap hit the Saver key; the island
# opens Home on any other tap while the low card shows.
#   bash quickshell/tests/qml/powersaver.sh        exit 0 = pass
set -u
here="$(cd "$(dirname "$0")" && pwd)"
qs_root="$(cd "$here/../.." && pwd)"
tmp="$(mktemp -d)"
. "$(dirname "$0")/throwaway-home.inc"
trap 'rm -rf "${tmp:?}"' EXIT
cp -a "$qs_root/." "$tmp/"
mkdir -p "$tmp/state"
cat > "$tmp/shell.qml" <<'QML'
import QtQuick
import Quickshell
import "services" as QsServices
ShellRoot {
    id: root
    readonly property var pa: QsServices.PowerAlerts
    property var bad: []
    property int step: 0
    property bool realBefore: false
    Timer {
        interval: 900; running: true; repeat: true
        onTriggered: {
            var s = step++;
            if (s === 0) { if (!pa.ready) { step--; return } pa.autoMs = 400; pa.real(); return }   // the service reacts only once ready (3 s); the real mode arrives over D-Bus meanwhile
            if (s === 1) { realBefore = pa.saving; pa.fake(9, 0); return } // 10 % warning, nobody taps
            if (s === 2) {
                // already in power saver: nothing to do; else it would turn it on
                if (pa.autoWould !== !realBefore) bad.push("safety net " + pa.autoWould + " with power saver " + realBefore);
                if (pa.saving !== realBefore) bad.push("a pretend battery changed the real power mode");
                pa.real(); return
            }
            if (s === 3) { pa.chose = true; pa.fake(9, 0); return }   // the owner already chose
            if (s === 4) { if (pa.autoWould) bad.push("safety net overrode the owner's choice"); pa.real(); return }
            if (s === 5) { pa.fake(18, 0); return }                    // 20 %: no Saver key, no safety net
            if (s === 6) { if (pa.autoWould) bad.push("safety net at 20 %"); pa.real(); return }
            if (s === 7) { pa.fake(9, 0); pa.fake(9, 1); return }       // plugged in before the wait ends
            if (s === 8) {
                if (pa.autoWould) bad.push("safety net while plugged in");
                pa.real();
                if (pa.overSaver(Qt.point(5, 5))) bad.push("overSaver without a card");
                pa.saverHit = p => p.x > 100;
                if (!pa.overSaver(Qt.point(120, 5)) || pa.overSaver(Qt.point(50, 5))) bad.push("overSaver does not ask the card");
                pa.saverHit = null;
                console.log("RESULT POWERSAVER " + (bad.length ? bad.join("; ") : "ok"));
                Qt.quit();
            }
        }
    }
}
QML
log="$(cd "$tmp" && XDG_STATE_HOME="$tmp/state" QT_QPA_PLATFORM=offscreen timeout 40 quickshell -p "$tmp/shell.qml" 2>&1 | sed -E 's/\x1b\[[0-9;]*m//g')"
fail=0
if printf '%s\n' "$log" | grep -E 'PowerAlerts' | grep -qE 'ReferenceError|TypeError|Unable to assign|is not defined'; then printf '%s\n' "$log" | grep PowerAlerts | head; fail=1; fi
printf '%s\n' "$log" | grep -q 'RESULT POWERSAVER ok' || { printf '%s\n' "$log" | grep 'RESULT POWERSAVER' || printf '%s\n' "$log" | tail -15; fail=1; }
w="$qs_root/qi/rosa/overlays/IslandWindow.qml"
[ "$(grep -c 'YEMI-Shell: low battery tap' "$w")" -eq 2 ] && grep -qF 'function openHomeFromLow()' "$w" \
  && grep -qF 'card.pw.saverHit = card.hitsSaver' "$qs_root/qi/yemi/notchpower/LowCard.qml" \
  || { echo "rosa is not patched for the low battery tap (run qi/tools/qi-yemi.py)"; fail=1; }
[ "$fail" = 0 ] && echo "PASS powersaver" || { echo "FAIL powersaver"; exit 1; }
