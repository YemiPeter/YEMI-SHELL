#!/usr/bin/env bash
# The island's Bluetooth strip (owner, 2026-12-24; qi/yemi/notchbt/, services/BtEvents.qml): a device
# connecting or leaving shows its icon, name and status, the owner's bar battery and the %, or Left, Right
# and Case for earbuds. Runs a real Quickshell on a copy of the shell with BtEvents' own pretend devices,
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
import "qi/yemi/notchbt" as N
ShellRoot {
    FloatingWindow { implicitWidth: 460; implicitHeight: 60
        N.BtStrip { id: strip; width: 420; height: 40; active: true } }
    function find(item, name) {
        if (!item) return null;
        if (item.objectName === name) return item;
        var kids = item.children || [];
        for (var i = 0; i < kids.length; i++) { var f = find(kids[i], name); if (f) return f; }
        return null;
    }
    function texts(item, out) {
        if (!item) return out;
        if (typeof item.text === "string" && item.visible !== false) out.push(item.text);
        var kids = item.children || [];
        for (var i = 0; i < kids.length; i++) texts(kids[i], out);
        return out;
    }
    property var got: []
    Connections { target: QsServices.BtEvents; function onChanged(on) { got.push(on ? "on" : "off") } }
    Timer {
        interval: 800; running: true
        onTriggered: {
            var bad = [], E = QsServices.BtEvents;
            E.fake("connect", "Sony Pulse Elite", "audio-headset", 0.82, "");
            var t = texts(strip, []).join("|");
            if (find(strip, "notchBtName").text !== "Sony Pulse Elite" || find(strip, "notchBtStatus").text !== "Connected") bad.push("connected strip " + t);
            if (t.indexOf("82%") < 0 || !find(strip, "notchBtBattery").visible) bad.push("no battery: " + t);
            if (find(strip, "notchBtIcon").text !== "󰋋") bad.push("headset icon " + find(strip, "notchBtIcon").text);
            E.fake("connect", "AirPods Pro", "audio-headset", -1, "L:0.82,R:0.79,Case:0.15");
            t = texts(strip, []).join("|");
            if (["L", "R", "Case", "82%", "79%", "15%"].some(function (w) { return t.indexOf(w) < 0 })) bad.push("earbud parts " + t);
            E.fake("connect", "JBL Flip 6", "audio-card", -1, "");
            if (find(strip, "notchBtBattery").visible) bad.push("a speaker with no battery shows one");
            E.fake("disconnect", "Sony Pulse Elite", "audio-headset", -1, "");
            if (find(strip, "notchBtStatus").text !== "Disconnected") bad.push("disconnected strip " + find(strip, "notchBtStatus").text);
            if (got.join(",") !== "on,on,on,off") bad.push("events " + got.join(","));
            console.log("RESULT NOTCHBT " + (bad.length ? "bad " + bad.join("; ") : "ok"));
            Qt.quit();
        }
    }
}
QML
log="$(cd "$tmp" && QT_QPA_PLATFORM=offscreen timeout 40 quickshell -p "$tmp/shell.qml" 2>&1 | sed -E 's/\x1b\[[0-9;]*m//g')"
errors="$(printf '%s\n' "$log" | grep -E 'notchbt|BtEvents|NotchBattery' | grep -E 'is not a type|ReferenceError|TypeError|is not defined|unavailable|Unable to assign|Cannot assign' || true)"
if [ -n "$errors" ]; then printf '%s\n' "$errors"; echo "DONE bad=1 (load errors)"; exit 1; fi
if ! printf '%s\n' "$log" | grep -q 'RESULT NOTCHBT ok'; then
    printf '%s\n' "$log" | grep 'RESULT NOTCHBT' || printf '%s\n' "$log" | tail -15
    echo "DONE bad=1"; exit 1
fi
o="$qs_root/qi/rosa/overlays"
grep -qF "'bt' /* YEMI-Shell: bt */" "$qs_root/qi/island-shelf/ActivityData.qml" \
  && grep -qF 'YEMI-Shell: bt: the Bluetooth strip stays small' "$o/IslandWindow.qml" \
  && grep -qF 'NotchBt.BtStrip' "$o/IslandPill.qml" && grep -qF 'target: QsSvc.BtEvents' "$o/IslandSources.qml" \
  && [ ! -e "$o/cards/BtCard.qml" ] && ! grep -qF 'src.lastBt' "$o/IslandSources.qml" \
  || { echo "bluetooth strip: a rosa patch is missing (qi-yemi.py rosabt*)"; echo "DONE bad=1"; exit 1; }
echo "DONE bad=0"
