pragma Singleton
// YEMI-Shell bridge (not imported): Quickintosh's KeepAwake API (on for a while
// or until turned off) on top of the shell's own idle inhibitor
// (services/IdleInhibitor.qml), so the pill's caffeine and the island's keep
// awake are the same switch. Upstream's Python sleep-inhibit helper is not used.
import QtQuick
import Quickshell
import "../../services" as QsServices

Singleton {
    id: root

    readonly property bool enabled: QsServices.IdleInhibitor.inhibited
    property double until: 0
    property double now: Date.now()
    readonly property string error: ""
    readonly property int remainingMinutes: enabled && until > 0 ? Math.max(0, Math.ceil((until - now) / 60000)) : 0

    // Upstream lets several screens hold it on; one switch here.
    function claimOwner(owner) {}
    function releaseOwner(owner) {}

    // minutes: -1 = until turned off, 1..480 = for that long, 0 = off
    function start(minutes) {
        if (!Number.isInteger(minutes) || minutes < -1 || minutes > 480) return
        if (minutes === 0) { stop(); return }
        now = Date.now()
        until = minutes < 0 ? 0 : now + minutes * 60000
        QsServices.IdleInhibitor.inhibited = true
    }
    function stop() { until = 0; QsServices.IdleInhibitor.inhibited = false }
    function toggle() { if (enabled) stop(); else start(-1) }

    Connections {
        target: QsServices.IdleInhibitor
        function onInhibitedChanged() { if (!QsServices.IdleInhibitor.inhibited) root.until = 0 }
    }
    Timer {
        interval: 1000; repeat: true
        running: root.enabled && root.until > 0
        onTriggered: { root.now = Date.now(); if (root.now >= root.until) root.stop() }
    }
}
