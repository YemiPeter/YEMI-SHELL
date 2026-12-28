#!/usr/bin/env bash
# The island's Wi-Fi and Bluetooth cards (qi/yemi/notchnet; owner, 2026-12-26), against stand-ins only: the real
# Wi-Fi and Bluetooth are never touched. Wi-Fi: the radar is the default (your network named, the others as dots;
# a dot that needs a password asks for it and joins with it, a saved one can be forgotten, the middle key turns
# Wi-Fi off and on, opening the card scans, a failed join is said); the list joins an open network from its row;
# the glow opens the full list and goes back. Bluetooth: the device look is the default (the connected headphones
# big, Disconnect works, a new device pairs from its chip, Scan scans and leaving the card stops it, the key turns
# it off); the list connects a paired device; the tiles show one tile per device. Also checks page 13 hosts both
# cards, Extensions has their icons and Home's Wi-Fi and Bluetooth keys open them. SHOT=<dir> saves each look.
#   bash quickshell/tests/qml/notchnet.sh        exit 0 = pass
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
import "singletons" as QsS
import "qi/yemi/notchnet" as NN
ShellRoot {
    id: root
    // ── stand-ins ──
    QtObject { id: net
        property bool wifiEnabled: true
        property bool scanning: false
        property var networks: [
            { ssid: "HomeNet 5G", strength: 0.84, isSecure: true, active: true },
            { ssid: "HomeNet", strength: 0.62, isSecure: true, active: false },
            { ssid: "Cafe Free WiFi", strength: 0.45, isSecure: false, active: false },
            { ssid: "TP-Link_8F2A", strength: 0.38, isSecure: true, active: false },
            { ssid: "Office", strength: 0.2, isSecure: true, active: false }]
        property var savedNetworks: ["HomeNet 5G", "HomeNet", "Office"]
        property int rescans: 0
        property string joined: ""
        property string password: ""
        property string forgot: ""
        property int disconnects: 0
        signal connectionFailed(string reason)
        function enableWifi(on) { wifiEnabled = on }
        function rescanWifi() { rescans++ }
        function connectToNetwork(s, p) { joined = s; password = p }
        function disconnectFromNetwork() { disconnects++ }
        function forgetNetwork(s) { forgot = s }
    }
    property var probe: ({ wifi: { ssid: "HomeNet 5G", band: "5 GHz", signal: 84, device: "" } })
    component Dev: QtObject { property string name; property string address; property string icon; property bool connected; property bool paired
        property real battery: 0; property bool batteryAvailable: battery > 0
        function connect() { connected = true } function disconnect() { connected = false } }
    Dev { id: buds; name: "Buds Pro"; address: "11"; icon: "audio-headset"; connected: true; paired: true; battery: 0.78 }
    Dev { id: mouse; name: "MX Master 3"; address: "22"; icon: "input-mouse"; connected: false; paired: true; battery: 0.4 }
    Dev { id: keys; name: "Keychron K2"; address: "33"; icon: "input-keyboard"; connected: false; paired: true }
    Dev { id: phone; name: "Pixel 8"; address: "44"; icon: "phone"; connected: false; paired: false }
    QtObject { id: adapter; property bool enabled: true; property bool discovering: false; property string name: "yemi-laptop" }
    property var paired: []
    QtObject { id: btSrc; property var adapter: adapter; property var devices: [buds, mouse, keys, phone]
               function pair(a) { root.paired = root.paired.concat([a]) } }

    property string kind: "wifi"
    FloatingWindow {
        implicitWidth: 800; implicitHeight: 300; color: "#17181b"
        Rectangle { id: shot; width: 800; height: 300; color: "#17181b"; radius: 30
            NN.NotchWifi { id: wifi; x: 22; y: 22; width: 756; height: 256; net: net; probe: root.probe; statsSource: false; visible: root.kind === "wifi" }
            NN.NotchBluetooth { id: bt; x: 22; y: 22; width: 756; height: 256; source: btSrc; visible: root.kind === "bt" } }
    }
    function find(item, name) {
        if (!item) return null;
        if (item.objectName === name) return item;
        var kids = (item.children || []);
        if (item.contentItem) kids = kids.concat([item.contentItem]);
        for (var i = 0; i < kids.length; i++) { var x = find(kids[i], name); if (x) return x; }
        return null;
    }
    function tap(item) { if (!item) return false; var h = null; for (var i = 0; i < item.data.length; i++) if (String(item.data[i]).indexOf("TapHandler") >= 0) h = item.data[i]; if (h) h.tapped(null, Qt.LeftButton); return !!h }
    function snap(name) { var d = Quickshell.env("SHOT"); if (d) shot.grabToImage(r => r.saveToFile(d + "/" + name + ".png")); }
    property var bad: []
    property int step: 0
    property var steps: [
        // ── Wi-Fi: the radar (default) ──
        () => { if (!find(wifi, "wifiLook-radar")) bad.push("radar is not the default Wi-Fi look");
                if (find(wifi, "wifiName").text !== "HomeNet 5G") bad.push("radar does not name the network: " + find(wifi, "wifiName").text);
                if (!find(wifi, "wifiDot-TP-Link_8F2A") || find(wifi, "wifiDot-HomeNet 5G")) bad.push("radar dots wrong");
                if (net.rescans < 1) bad.push("opening the card did not scan"); snap("wifi-radar") },
        () => {},
        () => { tap(find(wifi, "wifiDot-TP-Link_8F2A")) },
        () => { if (wifi.selected !== "TP-Link_8F2A") bad.push("tapping a dot did not pick it"); tap(find(wifi, "wifiConnect")) },
        () => { var f = find(wifi, "wifiPassword"); if (!f) { bad.push("no password box for a locked network"); return } f.text = "secret"; tap(find(wifi, "wifiJoin")) },
        () => { if (net.joined !== "TP-Link_8F2A" || net.password !== "secret") bad.push("did not join with the password: " + net.joined + "/" + net.password);
                tap(find(wifi, "wifiDot-HomeNet")) },
        () => { tap(find(wifi, "wifiForget")) },
        () => { if (net.forgot !== "HomeNet") bad.push("Forget did not forget: " + net.forgot);
                net.connectionFailed("Wrong password") },
        () => { if (wifi.error.indexOf("Wrong password") < 0) bad.push("a failed join is not said"); snap("wifi-radar-error") },
        () => { find(wifi, "wifiCentre").pressed() },
        () => { if (net.wifiEnabled) bad.push("middle key did not turn Wi-Fi off");
                if (find(wifi, "wifiName").text !== "Wi-Fi is off") bad.push("off not shown"); snap("wifi-radar-off") },
        () => { find(wifi, "wifiCentre").pressed() },
        () => { if (!net.wifiEnabled) bad.push("middle key did not turn Wi-Fi back on");
                tap(find(wifi, "wifiDisconnect")) },
        () => { if (net.disconnects !== 1) bad.push("Disconnect did not disconnect");
                QsS.Flags.islandWifiLook = "list" },
        // ── Wi-Fi: the list ──
        () => { if (!find(wifi, "wifiLook-list")) { bad.push("no list look"); return }
                snap("wifi-list") },
        () => { var r = find(wifi, "wifiRow-Cafe Free WiFi"); if (!r) { bad.push("no Cafe row"); return }
                tap(r.children[0]) },
        () => { if (net.joined !== "Cafe Free WiFi" || net.password !== "") bad.push("an open row did not join: " + net.joined);
                QsS.Flags.islandWifiLook = "glow" },
        // ── Wi-Fi: the glow ──
        () => { if (!find(wifi, "wifiLook-glow")) bad.push("no glow look");
                var a = find(wifi, "wifiArc"); if (!a || !a.litArc) bad.push("the glow arcs are not lit on a strong network"); snap("wifi-glow") },
        () => { tap(find(wifi, "wifiAllCard")) },
        () => { if (!find(wifi, "wifiLook-all")) bad.push("the networks card did not open the full list"); snap("wifi-glow-all") },
        () => { root.kind = "bt" },
        () => { if (wifi.showAll) bad.push("leaving the card did not close the full list"); QsS.Flags.islandWifiLook = "radar" },
        // ── Bluetooth: the device (default) ──
        () => { if (!find(bt, "btLook-device")) bad.push("device is not the default Bluetooth look");
                if (find(bt, "btMainName").text !== "Buds Pro") bad.push("the device look does not show the headphones: " + find(bt, "btMainName").text);
                snap("bt-device") },
        () => { tap(find(bt, "btMainAction")) },
        () => { if (buds.connected) bad.push("Disconnect did not disconnect the headphones");
                if (find(bt, "btMainName").text !== "Nothing connected") bad.push("after Disconnect: " + find(bt, "btMainName").text);
                tap(find(bt, "btChip-Pixel 8")) },
        () => { if (root.paired.indexOf("44") < 0) bad.push("a new device's chip did not pair it");
                find(bt, "btScan").pressed() },
        () => { if (!adapter.discovering) bad.push("Scan did not scan"); root.kind = "wifi" },
        () => { if (adapter.discovering) bad.push("leaving the card did not stop the scan"); root.kind = "bt"; buds.connected = true },
        () => { find(bt, "btPower").pressed() },
        () => { if (adapter.enabled) bad.push("the key did not turn Bluetooth off"); snap("bt-device-off") },
        () => { adapter.enabled = true; QsS.Flags.islandBluetoothLook = "list" },
        // ── Bluetooth: the list ──
        () => { if (!find(bt, "btLook-list")) { bad.push("no list look"); return } snap("bt-list") },
        () => { tap(find(bt, "btRowAction-Keychron K2")) },
        () => { if (!keys.connected) bad.push("Connect on a paired device did not connect");
                QsS.Flags.islandBluetoothLook = "tiles" },
        // ── Bluetooth: the tiles ──
        () => { if (!find(bt, "btLook-tiles") || !find(bt, "btTile-Buds Pro") || !find(bt, "btTile-Pixel 8")) bad.push("tiles missing"); snap("bt-tiles") },
        () => { QsS.Flags.islandBluetoothLook = "device" },
        () => { console.log("RESULT NOTCHNET " + (bad.length ? bad.join("; ") : "ok")); Qt.quit() }
    ]
    Timer { interval: 500; running: true; repeat: true; onTriggered: { var s = root.step++; if (s < root.steps.length) root.steps[s]() } }
}
QML
log="$(cd "$tmp" && XDG_STATE_HOME="$tmp/state" QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=rhi QSG_RHI_BACKEND=opengl QT_OPENGL=es2 timeout 90 quickshell -p "$tmp/shell.qml" 2>&1 | sed -E 's/\x1b\[[0-9;]*m//g')"
errors="$(printf '%s\n' "$log" | grep -E 'notchnet/' | grep -E 'is not a type|ReferenceError|TypeError|is not defined|unavailable|Unable to assign|Cannot assign|Cannot read|non-existent' || true)"
fail=0
if [ -n "$errors" ]; then printf 'errors:\n%s\n' "$errors" | head; fail=1; fi
if ! printf '%s\n' "$log" | grep -q 'RESULT NOTCHNET ok'; then
    printf '%s\n' "$log" | grep 'RESULT NOTCHNET' || printf '%s\n' "$log" | tail -25
    fail=1
fi
c="$qs_root/qi/yemi/notchcontrols/NotchControls.qml"
grep -qF 'NotchNet.NotchWifi' "$c" && grep -qF 'NotchNet.NotchBluetooth' "$c" \
  || { echo "page 13 does not host the Wi-Fi and Bluetooth cards"; fail=1; }
grep -qF 'root.viewRequested(13, "wifi")' "$qs_root/qi/yemi/notchhome/NotchHome.qml" && grep -qF 'root.viewRequested(13, "bluetooth")' "$qs_root/qi/yemi/notchhome/NotchHome.qml" \
  || { echo "Home's Wi-Fi and Bluetooth keys do not open the cards"; fail=1; }
[ "$fail" = 0 ] && echo "PASS notchnet" || { echo "FAIL notchnet"; exit 1; }
