pragma Singleton
import QtQuick
import Quickshell
// Test fake of the shell service of the same name (only what the island adapters read).
Singleton {
    property real cpuPerc: 0
    property real cpuTemp: 0
    property var cpuUsageHistory: []
    property real memUsed: 0
    property real memTotal: 1
    readonly property real memPerc: memTotal > 0 ? memUsed / memTotal : 0
    property var memoryUsageHistory: []
    property real diskUsed: 0
    property real diskTotal: 1
    readonly property real diskPerc: diskTotal > 0 ? diskUsed / diskTotal : 0
    property real downloadSpeed: 0
    property real uploadSpeed: 0
    property var networkHistory: []
    property bool active: false
    function ensureRunning() { active = true; }
}
