pragma Singleton
// YEMI-Shell bridge (not imported): Quickintosh's ResourcesState API on top of
// the shell's own system monitor (services/SystemUsage.qml), so CPU, memory,
// disk and network are read once. The parts only theirs had stay here, and run
// only while a screen watches: the CPU's name (read once), session network
// totals, storage and battery history, and the apps using the most memory.
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower
import "../../services" as QsServices

Singleton {
    id: root

    readonly property var usage: QsServices.SystemUsage

    property int watchers: 0
    // The shell's monitor samples only while something watches: started by the first watcher, stopped
    // when the last one leaves (it used to keep sampling every 2 s for ever after the first look).
    function watch(active) { watchers = Math.max(0, watchers + (active ? 1 : -1)); if (watchers > 0) usage.ensureRunning(); else usage.stop() }
    property int topMemoryWatchers: 0

    readonly property real cpuPercent: usage.cpuPerc * 100
    property string cpuName: ""
    readonly property real cpuTempC: usage.cpuTemp
    readonly property bool cpuTempAvailable: usage.cpuTemp > 0

    readonly property real memoryPercent: usage.memPerc * 100
    readonly property real memoryUsedGb: usage.memUsed / 1073741824
    readonly property real memoryTotalGb: usage.memTotal / 1073741824

    readonly property real storagePercent: usage.diskPerc * 100
    readonly property real storageUsedGb: usage.diskUsed / 1073741824
    readonly property real storageTotalGb: usage.diskTotal / 1073741824
    readonly property string storageDevice: ""

    readonly property real netDownBps: usage.downloadSpeed
    readonly property real netUpBps: usage.uploadSpeed
    property real netTotalDownGb: 0
    property real netTotalUpGb: 0

    readonly property var cpuHistory: (usage.cpuUsageHistory || []).map(v => v * 100)
    readonly property var memoryHistory: (usage.memoryUsageHistory || []).map(v => v * 100)
    property var storageHistory: []
    property var batteryHistory: []
    property var topMemory: []

    function _push(list, value) {
        const next = list.concat([value])
        return next.length > 40 ? next.slice(next.length - 40) : next
    }

    // Extras, only while watched (no extra polling otherwise).
    Timer {
        interval: 2000; repeat: true; triggeredOnStart: true
        running: root.watchers > 0
        onTriggered: {
            root.netTotalDownGb += root.netDownBps * 2 / 1073741824
            root.netTotalUpGb += root.netUpBps * 2 / 1073741824
            const bat = UPower.displayDevice
            if (bat && bat.isLaptopBattery) root.batteryHistory = root._push(root.batteryHistory, Math.round(bat.percentage * 100))
            if (root.topMemoryWatchers > 0 && !topProc.running) topProc.running = true
        }
    }
    Timer {
        interval: 60000; repeat: true; triggeredOnStart: true
        running: root.watchers > 0
        onTriggered: root.storageHistory = root._push(root.storageHistory, root.storagePercent)
    }
    Process {
        running: true
        command: ["sh", "-c", "awk -F': ' '/model name/{print $2; exit}' /proc/cpuinfo"]
        stdout: StdioCollector { onStreamFinished: root.cpuName = text.trim() }
    }
    Process {
        id: topProc
        command: ["sh", "-c", "ps -eo comm=,rss= --sort=-rss | head -n 60"]
        stdout: StdioCollector {
            onStreamFinished: {
                const sums = {}
                for (const line of text.trim().split("\n")) {
                    const m = line.trim().match(/^(.+?)\s+(\d+)$/)
                    if (m) sums[m[1]] = (sums[m[1]] || 0) + Number(m[2])
                }
                const list = Object.keys(sums).map(n => ({ name: n, mb: sums[n] / 1024 }))
                list.sort((a, b) => b.mb - a.mb)
                root.topMemory = list.slice(0, 6)
            }
        }
    }
}
