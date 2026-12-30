#!/usr/bin/env bash
# Wi-Fi on the island: network events from rosa's watch and NetworkManager's internet check (services/NetEvents.qml) become the words of its design
# (qi/yemi/notchshow, 32); no internet / sign-in hold. (Until 2026-12-30 a strip, now in the attic.)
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
import "qi/yemi/notchshow/show.js" as Show
ShellRoot {
    function says(want, look, why) { const D = Show.data("wifi", QsServices.NetEvents.last); if (D.text !== want || D.look !== look) bad.push(why + ": " + JSON.stringify(D)) }
    property var bad: []
    property var got: []
    Connections { target: QsServices.NetEvents; function onChanged() { got.push(QsServices.NetEvents.last.kind) } }
    Timer {
        interval: 2500; running: true
        onTriggered: {
            var E = QsServices.NetEvents;
            got = [];
            var wifi = function (sig) { return { ssid: "Home", signal: sig, freq: 5180, band: "5 GHz", device: "wlan0" } };
            // the real path: rosa's watch, then readings
            E.moved("Home", "", false, "");
            E.take({ connectivity: "full", wifi: wifi(85), metered: false, wired: null });
            says("Home", "on", "connected");
            E.moved("MTN 4G", "Home", false, "");
            says("MTN 4G", "on", "switched");
            E.take({ connectivity: "limited", wifi: wifi(85), metered: false, wired: null });
            says("No internet", "bad", "no internet"); if (!E.holding) bad.push("no internet not held");
            E.take({ connectivity: "limited", wifi: wifi(85), metered: false, wired: null });   // still: no second event
            E.take({ connectivity: "full", wifi: wifi(85), metered: false, wired: null });      // back
            if (E.holding) bad.push("still holding after the internet came back");
            E.take({ connectivity: "portal", wifi: wifi(70), metered: false, wired: null });
            says("Sign in needed", "bad", "sign-in"); if (!E.holding) bad.push("sign-in not held");
            E.take({ connectivity: "full", wifi: wifi(20), metered: false, wired: null });      // back, and weak
            E.take({ connectivity: "full", wifi: wifi(22), metered: false, wired: null });      // weak again: no repeat
            says("Weak signal", "weak", "weak");
            E.moved("", "MTN 4G", false, "");
            says("Disconnected", "off", "disconnected");
            E.moved("", "", true, "Cable");
            E.vpn(true, "wg0");
            if (Show.data("vpn", { on: E.last.kind === "vpnOn" }).text !== "VPN on") bad.push("vpn");
            var want = "connected,switched,noInternet,connected,portal,connected,weak,disconnected,cable,vpnOn";
            if (got.join(",") !== want) bad.push("events " + got.join(",") + " (want " + want + ")");
            E.fake("connected", "MTN hotspot", "", 60, "2.4 GHz", 1); says("MTN hotspot", "on", "the pretend hook");
            console.log("RESULT NOTCHWIFI " + (bad.length ? "bad " + bad.join("; ") : "ok"));
            Qt.quit();
        }
    }
}
QML
log="$(cd "$tmp" && QT_QPA_PLATFORM=offscreen timeout 40 quickshell -p "$tmp/shell.qml" 2>&1 | sed -E 's/\x1b\[[0-9;]*m//g')"
errors="$(printf '%s\n' "$log" | grep -E 'notchwifi|notchshow|NetEvents' | grep -E 'is not a type|ReferenceError|TypeError|is not defined|unavailable|Unable to assign|Cannot assign' || true)"
if [ -n "$errors" ]; then printf '%s\n' "$errors"; echo "DONE bad=1 (load errors)"; exit 1; fi
if ! printf '%s\n' "$log" | grep -q 'RESULT NOTCHWIFI ok'; then
    printf '%s\n' "$log" | grep 'RESULT NOTCHWIFI' || printf '%s\n' "$log" | tail -15
    echo "DONE bad=1"; exit 1
fi
o="$qs_root/qi/rosa/overlays"
grep -qF "'net','vpn' /* YEMI-Shell: net */" "$qs_root/qi/island-shelf/ActivityData.qml" \
  && grep -qF 'YEMI-Shell: net: the Wi-Fi strip stays small' "$o/IslandWindow.qml" \
  && ! grep -qF 'NetStrip' "$o/IslandPill.qml" && grep -qF 'QsSvc.NetEvents.moved(' "$o/IslandSources.qml" \
  && grep -qF 'QsSvc.NetEvents.vpn(' "$o/IslandSources.qml" \
  && [ ! -e "$o/cards/NetCard.qml" ] && [ ! -e "$o/cards/VpnCard.qml" ] \
  || { echo "wifi: a rosa patch is missing (qi-yemi.py rosanet*)"; echo "DONE bad=1"; exit 1; }
echo "DONE bad=0"
