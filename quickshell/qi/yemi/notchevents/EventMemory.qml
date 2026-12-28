pragma Singleton
// YEMI-Shell: what the island's pop-ups need to remember (owner, 2026-12-26): the sound output before the last
// change (for "Switch back") and how many notifications arrived while Do not disturb was on (for "3 held
// back" when it turns off), and what came in while you were away (idle 5 minutes or more, the lock screen too):
// when you come back, `back(total)` asks the island for the "Welcome back" card. Counts notifications from the
// shell's one server, read only (only app names and counts are kept, never their words).
import QtQuick
import Quickshell
import Quickshell.Services.Pipewire
import Quickshell.Wayland
import Quickshell.Io
import "../../../singletons" as QsSingletons
import "notchevents.js" as E
import qs.qi.ui.topbar.statusarea.notifcenter
import "../../../modules/pill/Singletons" as PillS

Singleton {
    id: mem
    property string sinkNow: Pipewire.defaultAudioSink ? Pipewire.defaultAudioSink.name : ""
    property string sinkBefore: ""
    property int held: 0
    readonly property bool dnd: NotifService.dndEnabled

    Connections {
        target: Pipewire
        function onDefaultAudioSinkChanged() {
            const name = Pipewire.defaultAudioSink ? Pipewire.defaultAudioSink.name : "";
            if (name === "" || name === mem.sinkNow) return;
            mem.sinkBefore = mem.sinkNow;
            mem.sinkNow = name;
        }
    }
    // the output before the change, if it is still there
    readonly property var before: {
        const list = Pipewire.nodes ? Pipewire.nodes.values : [];
        for (let i = 0; i < list.length; i++) if (list[i] && list[i].name === mem.sinkBefore && list[i].isSink && !list[i].isStream) return list[i];
        return null;
    }
    function switchBack() { if (mem.before) Pipewire.preferredDefaultAudioSink = mem.before; }

    onDndChanged: if (mem.dnd) mem.held = 0

    // while you were away
    signal back(int total)
    property bool away: false
    property var awayCounts: ({})
    property var awayList: []          // [{ app, count }], most first: the Welcome back card's pills
    readonly property int awayTotal: E.total(mem.awayList)
    function leave() { mem.away = true; mem.awayCounts = ({}); }
    function arrive() {
        if (!mem.away) return;
        mem.away = false;
        mem.awayList = E.awaySummary(mem.awayCounts);
        if (mem.awayTotal > 0) mem.back(mem.awayTotal);
    }
    IdleMonitor {
        timeout: 300
        respectInhibitors: false
        onIsIdleChanged: isIdle ? mem.leave() : mem.arrive()
    }

    // Remind me later: notifications to bring back, [{ entry, at }] (kept until the shell restarts)
    signal due(var entry)
    property var pending: []
    function later(entry, at) { mem.pending = mem.pending.concat([{ entry: entry, at: at }]); }
    Timer {
        interval: 15000; repeat: true; running: mem.pending.length > 0
        onTriggered: {
            const now = Date.now(), keep = [];
            for (const p of mem.pending) { if (p.at <= now) mem.due(p.entry); else keep.push(p); }
            mem.pending = keep;
        }
    }

    // Favourite people (Flags.islandFavourites)
    function isFavourite(app, summary) { return E.isFavourite(QsSingletons.Flags.islandFavourites, app, summary); }
    function toggleFavourite(name) { QsSingletons.Flags.islandFavourites = E.toggleFavourite(QsSingletons.Flags.islandFavourites, name); }

    // System updates: checkupdates (read only) 2 minutes after start, then every 6 hours; a new count asks for
    // the card once
    signal updatesReady(int count)
    property int updateCount: 0
    property string updateLine: ""
    property int shownCount: 0
    Process {
        id: check
        command: ["checkupdates"]
        stdout: StdioCollector { id: out }
        onExited: (code) => {
            const u = E.updates(code === 0 ? out.text : "");
            mem.updateCount = u.count; mem.updateLine = u.line;
            if (u.count > 0 && u.count !== mem.shownCount) { mem.shownCount = u.count; mem.updatesReady(u.count); }
        }
    }
    Timer { interval: 120000; running: true; onTriggered: { check.running = true; daily.start() } }
    Timer { id: daily; interval: 6 * 3600000; repeat: true; onTriggered: check.running = true }

    Connections {
        target: PillS.Notifs
        function onReceived(notification) {
            if (mem.dnd && !NotifService.passesDnd(notification)) mem.held++;
            if (mem.away) mem.awayCounts = E.countIn(mem.awayCounts, notification ? notification.appName : "");
        }
    }
}
