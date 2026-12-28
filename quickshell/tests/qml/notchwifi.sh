#!/usr/bin/env bash
# The island's Wi-Fi strip (owner, 2026-12-24; qi/yemi/notchwifi/, services/NetEvents.qml): network events
# from rosa's watch and NetworkManager's internet check become one slim strip; no internet / sign-in hold.
# Runs a real Quickshell on a copy of the shell, and checks rosa is patched.
#   bash quickshell/tests/qml/notchwifi.sh     exit 0 = pass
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
import "qi/yemi/notchwifi" as N
ShellRoot {
    FloatingWindow { implicitWidth: 420; implicitHeight: 60
        N.NetStrip { id: strip; width: 380; height: 40; active: true } }
    function find(item, name) {
        if (!item) return null;
        if (item.objectName === name) return item;
        var kids = item.children || [];
        for (var i = 0; i < kids.length; i++) { var f = find(kids[i], name); if (f) return f; }
        return null;
    }
    property var got: []
    Connections { target: QsServices.NetEvents; function onChanged() { got.push(QsServices.NetEvents.last.kind) } }
    Timer {
        interval: 2500; running: true
        onTriggered: {
            var bad = [], E = QsServices.NetEvents;
            got = [];
            var wifi = function (sig) { return { ssid: "Home", signal: sig, freq: 5180, band: "5 GHz", device: "wlan0" } };
            // the real path: rosa's watch, then readings
            E.moved("Home", "", false, "");
            E.take({ connectivity: "full", wifi: wifi(85), metered: false, wired: null });
            if (find(strip, "notchNetName").text !== "Home" || find(strip, "notchNetStatus").text !== "Connected") bad.push("connected strip");
            if (find(strip, "notchNetDetailText").text !== "5 GHz") bad.push("detail " + find(strip, "notchNetDetailText").text);
            E.moved("MTN 4G", "Home", false, "");
            if (find(strip, "notchNetStatus").text !== "from Home") bad.push("switched " + find(strip, "notchNetStatus").text);
            E.take({ connectivity: "limited", wifi: wifi(85), metered: false, wired: null });
            if (!E.holding || find(strip, "notchNetStatus").text !== "No internet" || !find(strip, "notchNetKey").visible) bad.push("no internet not held with Settings");
            E.take({ connectivity: "limited", wifi: wifi(85), metered: false, wired: null });   // still: no second event
            E.take({ connectivity: "full", wifi: wifi(85), metered: false, wired: null });      // back
            if (E.holding) bad.push("still holding after the internet came back");
            E.take({ connectivity: "portal", wifi: wifi(70), metered: false, wired: null });
            if (!find(strip, "notchNetKey").visible || find(strip, "notchNetKey").word !== "open") bad.push("sign-in has no open key");
            E.take({ connectivity: "full", wifi: wifi(20), metered: false, wired: null });      // back, and weak
            E.take({ connectivity: "full", wifi: wifi(22), metered: false, wired: null });      // weak again: no repeat
            E.moved("", "MTN 4G", false, "");
            if (find(strip, "notchNetStatus").text !== "Disconnected") bad.push("disconnected strip");
            E.moved("", "", true, "Cable");
            E.vpn(true, "wg0");
            if (find(strip, "notchNetName").text !== "VPN on" || find(strip, "notchNetStatus").text !== "wg0") bad.push("vpn strip");
            var want = "connected,switched,noInternet,connected,portal,connected,weak,disconnected,cable,vpnOn";
            if (got.join(",") !== want) bad.push("events " + got.join(",") + " (want " + want + ")");
            // the pretend hook
            E.fake("connected", "MTN hotspot", "", 60, "2.4 GHz", 1);
            if (!/B$/.test(find(strip, "notchNetDetailText").text)) bad.push("metered link shows no data used: " + find(strip, "notchNetDetailText").text);
            console.log("RESULT NOTCHWIFI " + (bad.length ? "bad " + bad.join("; ") : "ok"));
            Qt.quit();
        }
    }
}
QML
log="$(cd "$tmp" && QT_QPA_PLATFORM=offscreen timeout 40 quickshell -p "$tmp/shell.qml" 2>&1 | sed -E 's/\x1b\[[0-9;]*m//g')"
errors="$(printf '%s\n' "$log" | grep -E 'notchwifi|NetEvents|WifiGlyph' | grep -E 'is not a type|ReferenceError|TypeError|is not defined|unavailable|Unable to assign|Cannot assign' || true)"
if [ -n "$errors" ]; then printf '%s\n' "$errors"; echo "DONE bad=1 (load errors)"; exit 1; fi
if ! printf '%s\n' "$log" | grep -q 'RESULT NOTCHWIFI ok'; then
    printf '%s\n' "$log" | grep 'RESULT NOTCHWIFI' || printf '%s\n' "$log" | tail -15
    echo "DONE bad=1"; exit 1
fi
o="$qs_root/qi/rosa/overlays"
grep -qF "'net','vpn' /* YEMI-Shell: net */" "$qs_root/qi/island-shelf/ActivityData.qml" \
  && grep -qF 'YEMI-Shell: net: the Wi-Fi strip stays small' "$o/IslandWindow.qml" \
  && grep -qF 'NotchWifi.NetStrip' "$o/IslandPill.qml" && grep -qF 'QsSvc.NetEvents.moved(' "$o/IslandSources.qml" \
  && grep -qF 'QsSvc.NetEvents.vpn(' "$o/IslandSources.qml" \
  && [ ! -e "$o/cards/NetCard.qml" ] && [ ! -e "$o/cards/VpnCard.qml" ] \
  || { echo "wifi strip: a rosa patch is missing (qi-yemi.py rosanet*)"; echo "DONE bad=1"; exit 1; }
echo "DONE bad=0"
