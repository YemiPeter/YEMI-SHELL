pragma Singleton
// YEMI-Shell: is the laptop running hot? Reads the processor's own sensor and the fan every 5 seconds (two small files,
// no process), only while the resting island's Running hot face is on (Flags.islandRestHot). `hot` needs about 15
// seconds of heat, so a short burst never shows, and lets go only once it has cooled (notchrest.js heatStep).
// preview(deg) shows a pretend temperature for 20 seconds: qs ipc ... call rosaIsland heat 86
import QtQuick
import Quickshell
import Quickshell.Io
import "../singletons" as QsSingletons
import "../qi/yemi/notchrest/notchrest.js" as R

Singleton {
    id: root
    readonly property bool enabled: QsSingletons.Flags.islandRestHot !== "off"
    property real real_temp: 0
    property int real_rpm: 0
    property int fanMax: 5000
    property bool hasFan: false
    property var state: ({ hot: false, high: 0 })
    property int pretend: 0
    readonly property real temp: pretend > 0 ? pretend : real_temp
    readonly property int rpm: pretend > 0 ? Math.round(fanMax * (pretend >= R.VERY_HOT ? 0.95 : 0.7)) : real_rpm
    readonly property bool hot: enabled && (pretend > 0 ? pretend >= R.HOT : state.hot)

    function preview(deg) { pretend = Math.max(0, Math.min(110, Math.round(deg) || 0)); if (pretend > 0) previewEnd.restart(); }
    Timer { id: previewEnd; interval: 20000; onTriggered: root.pretend = 0 }

    Process {
        running: root.enabled
        command: ["sh", Quickshell.shellPath("scripts/heat-sensors.sh")]
        stdout: StdioCollector { onStreamFinished: {
            var p = text.trim().split("|");
            tempFile.path = p[0] || "";
            fanFile.path = p[1] || "";
            root.hasFan = !!p[1];
            root.fanMax = parseInt(p[2]) || 5000;
        } }
    }
    FileView { id: tempFile; printErrors: false
        onLoaded: { var t = parseInt(text()); if (t > 0) { root.real_temp = t / 1000; root.state = R.heatStep(root.state, root.real_temp); } } }
    FileView { id: fanFile; printErrors: false; onLoaded: root.real_rpm = parseInt(text()) || 0 }
    Timer { interval: 5000; repeat: true; running: root.enabled && tempFile.path !== ""
        onTriggered: { tempFile.reload(); if (root.hasFan) fanFile.reload(); } }
}
