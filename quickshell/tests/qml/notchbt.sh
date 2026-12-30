#!/usr/bin/env bash
# Bluetooth on the island: what services/BtEvents.qml hears becomes the words of its design (qi/yemi/notchshow, 33): the device, its battery, or left, right
# and case for earbuds. (Until 2026-12-30 a strip, now in the attic.) Runs a real Quickshell on a copy of the shell with BtEvents' own pretend devices,
# and checks rosa is patched.
#   bash quickshell/tests/qml/notchbt.sh     exit 0 = pass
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
import "qi/yemi/notchshow/show.js" as Show
ShellRoot {
    function now() { const E = QsServices.BtEvents, d = E.last; return Show.data("bluetooth", { on: E.lastOn, device: d }) }
    property var got: []
    Connections { target: QsServices.BtEvents; function onChanged(on) { got.push(on ? "on" : "off") } }
    Timer {
        interval: 800; running: true
        onTriggered: {
            var bad = [], E = QsServices.BtEvents;
            var D;
            E.fake("connect", "Sony Pulse Elite", "audio-headset", 0.82, ""); D = now();
            if (D.look !== "phones" || D.title !== "Sony Pulse Elite" || D.sub !== "Battery 82%" || !D.on) bad.push("a headset " + JSON.stringify(D));
            E.fake("connect", "AirPods Pro", "audio-headset", -1, "L:0.82,R:0.79,Case:0.15"); D = now();
            if (D.look !== "buds" || D.sub !== "Left 82%, right 79%, case 15%" || D.parts.map(p => p.l).join("") !== "LRC") bad.push("earbud parts " + JSON.stringify(D));
            E.fake("connect", "JBL Flip 6", "audio-card", -1, ""); D = now();
            if (D.parts.length || D.sub !== "Connected") bad.push("a speaker with no battery shows one " + JSON.stringify(D));
            E.fake("disconnect", "Sony Pulse Elite", "audio-headset", -1, ""); D = now();
            if (D.on || D.sub !== "Disconnected") bad.push("disconnected " + JSON.stringify(D));
            if (got.join(",") !== "on,on,on,off") bad.push("events " + got.join(","));
            console.log("RESULT NOTCHBT " + (bad.length ? "bad " + bad.join("; ") : "ok"));
            Qt.quit();
        }
    }
}
QML
log="$(cd "$tmp" && QT_QPA_PLATFORM=offscreen timeout 40 quickshell -p "$tmp/shell.qml" 2>&1 | sed -E 's/\x1b\[[0-9;]*m//g')"
errors="$(printf '%s\n' "$log" | grep -E 'notchbt|notchshow|BtEvents' | grep -E 'is not a type|ReferenceError|TypeError|is not defined|unavailable|Unable to assign|Cannot assign' || true)"
if [ -n "$errors" ]; then printf '%s\n' "$errors"; echo "DONE bad=1 (load errors)"; exit 1; fi
if ! printf '%s\n' "$log" | grep -q 'RESULT NOTCHBT ok'; then
    printf '%s\n' "$log" | grep 'RESULT NOTCHBT' || printf '%s\n' "$log" | tail -15
    echo "DONE bad=1"; exit 1
fi
o="$qs_root/qi/rosa/overlays"
grep -qF "'bt' /* YEMI-Shell: bt */" "$qs_root/qi/island-shelf/ActivityData.qml" \
  && grep -qF 'YEMI-Shell: bt: the Bluetooth strip stays small' "$o/IslandWindow.qml" \
  && ! grep -qF 'BtStrip' "$o/IslandPill.qml" && grep -qF 'target: QsSvc.BtEvents' "$o/IslandSources.qml" \
  && [ ! -e "$o/cards/BtCard.qml" ] && ! grep -qF 'src.lastBt' "$o/IslandSources.qml" \
  || { echo "bluetooth: a rosa patch is missing (qi-yemi.py rosabt*)"; echo "DONE bad=1"; exit 1; }
echo "DONE bad=0"
