pragma Singleton
import QtQuick
import Quickshell
// Test fake of the shell service of the same name (only what the island adapters read).
Singleton {
    property bool wifiEnabled: false
    property var networks: []
    property bool scanning: false
    property var active: null
    property string ssid: "Not Connected"
    property bool connected: false
    property int signalStrength: 0
    property var saved: []
    signal connectionFailed(string reason)
    property string lastConnect: ""
    function isNetworkSaved(s) { return saved.indexOf(s) >= 0; }
    function connectToNetwork(s, p) { lastConnect = s; }
    function disconnectFromNetwork() {}
    function rescanWifi() { scanning = true; }
    function toggleWifi() { wifiEnabled = !wifiEnabled; }
}
