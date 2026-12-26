pragma Singleton
// YEMI-Shell bridge (not imported): Quickintosh's KeepAwake API (on for a while
// or until turned off) on top of the shell's own idle inhibitor
// (services/IdleInhibitor.qml), so the pill's caffeine and the island's keep
// awake are the same switch. Upstream's Python sleep-inhibit helper is not used.
import QtQuick
import Quickshell
import Quickshell.Io
import "../../services" as QsServices

Singleton {
    id: root

    readonly property bool enabled: QsServices.IdleInhibitor.inhibited
    property double until: 0
    property double now: Date.now()
    readonly property string error: ""
    readonly property int remainingMinutes: enabled && until > 0 ? Math.max(0, Math.ceil((until - now) / 60000)) : 0
    // YEMI-Shell: the length chosen (ms; 0 = until turned off), so the island's coffee cup can drain
    property double total: 0
    readonly property double remainingMs: enabled && until > 0 ? Math.max(0, until - now) : 0

    // YEMI-Shell: how long it stayed on today and in how many turns (the island's Stay awake "Today"), kept in
    // ~/.local/state/yemi-shell/awake-today.json so a restart does not lose the day. Counts every way it was
    // turned on (the bar's coffee cup too), since all of them are this one switch.
    property double onSince: 0
    readonly property double todayMs: store.day === root.dayOf(now) ? store.ms + (enabled && onSince > 0 ? Math.max(0, now - onSince) : 0)
                                                                    : (enabled && onSince > 0 ? Math.max(0, now - Math.max(onSince, root.midnight(now))) : 0)
    readonly property int todaySessions: store.day === root.dayOf(now) ? store.sessions : (enabled ? 1 : 0)
    function dayOf(ms) { var d = new Date(ms); return d.getFullYear() + "-" + (d.getMonth() + 1) + "-" + d.getDate() }
    function midnight(ms) { var d = new Date(ms); d.setHours(0, 0, 0, 0); return d.getTime() }
    function _closeTurn() {
        if (!(root.onSince > 0)) return
        var t = Date.now(), today = root.dayOf(t)
        if (store.day !== today) { store.day = today; store.ms = 0; store.sessions = 1 }   // the turn ran past midnight: count today's part
        store.ms += Math.max(0, t - Math.max(root.onSince, root.midnight(t)))
        root.onSince = 0
        file.writeAdapter()
    }
    function _openTurn() {
        var t = Date.now(), today = root.dayOf(t)
        if (store.day !== today) { store.day = today; store.ms = 0; store.sessions = 0 }
        store.sessions += 1
        root.onSince = t
        file.writeAdapter()
    }
    onEnabledChanged: if (enabled) _openTurn(); else _closeTurn()
    Component.onCompleted: if (enabled) _openTurn()
    FileView {
        id: file
        path: (Quickshell.env("XDG_STATE_HOME") || (Quickshell.env("HOME") + "/.local/state")) + "/yemi-shell/awake-today.json"
        blockLoading: true
        printErrors: false
        onAdapterUpdated: writeAdapter()
        JsonAdapter { id: store; property string day: ""; property double ms: 0; property int sessions: 0 }
    }

    // YEMI-Shell: what the resting island shows; preview() pretends for 20 seconds without touching the real switch
    // (minutes left of an hour; 0 = until turned off; negative ends it).
    property int pretend: -1
    property double pretendEnd: 0
    readonly property bool resting: enabled || pretend >= 0
    readonly property double restLeft: pretend >= 0 ? pretend * 60000 : remainingMs
    readonly property double restTotal: pretend >= 0 ? (pretend > 0 ? Math.max(60, pretend) * 60000 : 0) : (until > 0 ? total : 0)
    readonly property double restEnd: pretend >= 0 ? pretendEnd : until
    function preview(minutes) { pretendEnd = Date.now() + minutes * 60000; pretend = minutes >= 0 ? minutes : -1; if (pretend >= 0) previewEnd.restart(); return pretend }
    function turnOff() { if (pretend >= 0) pretend = -1; else stop() }
    Timer { id: previewEnd; interval: 20000; onTriggered: root.pretend = -1 }

    // Upstream lets several screens hold it on; one switch here.
    function claimOwner(owner) {}
    function releaseOwner(owner) {}

    // minutes: -1 = until turned off, 1..480 = for that long, 0 = off
    function start(minutes) {
        if (!Number.isInteger(minutes) || minutes < -1 || minutes > 480) return
        if (minutes === 0) { stop(); return }
        now = Date.now()
        until = minutes < 0 ? 0 : now + minutes * 60000
        total = minutes < 0 ? 0 : minutes * 60000
        QsServices.IdleInhibitor.inhibited = true
    }
    function stop() { until = 0; total = 0; QsServices.IdleInhibitor.inhibited = false }
    function toggle() { if (enabled) stop(); else start(-1) }

    Connections {
        target: QsServices.IdleInhibitor
        function onInhibitedChanged() { if (!QsServices.IdleInhibitor.inhibited) { root.until = 0; root.total = 0 } }
    }
    Timer {
        interval: 1000; repeat: true
        running: root.enabled
        onTriggered: { root.now = Date.now(); if (root.until > 0 && root.now >= root.until) root.stop() }
    }
}
