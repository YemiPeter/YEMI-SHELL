pragma Singleton

import QtQuick
import "../../../services" as QsServices

// Adapter: the shell's system usage sampler (services/SystemUsage.qml) in
// latto's units: percent, GiB and bytes per second. Histories are percent.
QtObject {
    readonly property var usage: QsServices.SystemUsage
    readonly property real gib: 1073741824

    readonly property real cpu: (usage.cpuPerc || 0) * 100
    readonly property real memory: (usage.memPerc || 0) * 100
    readonly property real memoryUsedGiB: (usage.memUsed || 0) / gib
    readonly property real memoryTotalGiB: (usage.memTotal || 0) / gib
    readonly property real disk: (usage.diskPerc || 0) * 100
    readonly property real diskUsedGiB: (usage.diskUsed || 0) / gib
    readonly property real diskTotalGiB: (usage.diskTotal || 0) / gib
    readonly property real downRate: usage.downloadSpeed || 0
    readonly property real upRate: usage.uploadSpeed || 0
    readonly property real temperature: usage.cpuTemp || 0

    readonly property var cpuHistory: (usage.cpuUsageHistory || []).map(v => v * 100)
    readonly property var memoryHistory: (usage.memoryUsageHistory || []).map(v => v * 100)
    readonly property var downHistory: (usage.networkHistory || []).map(h => h.download || 0)
    readonly property var upHistory: (usage.networkHistory || []).map(h => h.upload || 0)

    Component.onCompleted: usage.ensureRunning()
}
