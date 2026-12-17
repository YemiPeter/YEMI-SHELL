pragma Singleton

import QtQuick
import Quickshell
import "../../../services" as QsServices

// Adapter: the shell's Wi-Fi service (services/Network.qml) under latto's
// Network API. Rows use latto's shape { ssid, signal, security, secure,
// enterprise, active, known }. Captive-portal detection is not in the shell
// yet, so portal is always false.
QtObject {
    id: root

    readonly property bool wifiEnabled: !!QsServices.Network.wifiEnabled
    readonly property bool scanning: !!QsServices.Network.scanning
    readonly property bool portal: false

    readonly property var networks: {
        const list = QsServices.Network.networks || [];
        const rows = [];
        for (let i = 0; i < list.length; i++) {
            const n = list[i];
            if (!n || !n.ssid)
                continue;
            const security = n.security !== undefined ? String(n.security) : "";
            rows.push({
                ssid: n.ssid,
                signal: n.strength || 0,
                security: security,
                secure: !!n.isSecure,
                enterprise: /802\.1x|enterprise/i.test(security),
                active: !!n.active,
                known: QsServices.Network.isNetworkSaved(n.ssid)
            });
        }
        return rows.sort((a, b) => (b.active - a.active) || (b.signal - a.signal));
    }

    // Active connections, as latto's overview shows them ({ name }).
    readonly property var connections: QsServices.Network.active
        ? [{ name: QsServices.Network.active.ssid || QsServices.Network.ssid }] : []

    property string connecting: ""
    property string failedSsid: ""
    property string error: ""

    // The shell's Wi-Fi service polls on its own; a watcher only asks for a
    // fresh scan when the list opens.
    function watch() { if (wifiEnabled) QsServices.Network.rescanWifi(); }
    function unwatch() {}
    function toggleWifi() { QsServices.Network.toggleWifi(); }
    function scan(fresh) { QsServices.Network.rescanWifi(); }

    function connect(network, password, identity) {
        if (!network || !network.ssid)
            return;
        failedSsid = "";
        error = "";
        connecting = network.ssid;
        QsServices.Network.connectToNetwork(network.ssid, password || "");
    }

    function disconnect(network) { QsServices.Network.disconnectFromNetwork(); }
    function openPortal() {}

    property Connections events: Connections {
        target: QsServices.Network
        function onConnectionFailed(reason) {
            root.failedSsid = root.connecting;
            root.error = reason || "Could not connect";
            root.connecting = "";
        }
        function onActiveChanged() {
            const a = QsServices.Network.active;
            if (a && a.ssid === root.connecting)
                root.connecting = "";
        }
    }
}
