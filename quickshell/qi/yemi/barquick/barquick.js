.pragma library
// YEMI-Shell: the words of the bar's quick controls (BarQuickPanel.qml). Tests: tests/js/barquick.test.js.
function wifiText(on, ssid) { return !on ? "Off" : ssid ? ssid : "Not connected"; }
// names: the connected devices
function bluetoothText(present, on, names) {
    if (!present) return "No Bluetooth on this computer";
    if (!on) return "Off";
    var n = (names || []).filter(function (x) { return !!x; });
    return n.length === 0 ? "No device connected" : n.length === 1 ? n[0] : n[0] + " and " + (n.length - 1) + " more";
}
function percent(v) { return Math.round(Math.max(0, Math.min(1, +v || 0)) * 100); }
