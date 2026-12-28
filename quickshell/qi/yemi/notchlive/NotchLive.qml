// YEMI-Shell: the island's Live activities page (owner, 2026-12-25), in place of rosa's list (page 11). Gathers
// what runs now from the shell's services (recording, timer, focus, stopwatch, music, the next meeting,
// downloads, other apps' activities, stay awake, night light, Do not disturb, the file tray), ranks it with
// notchlive.js, and shows it in one of two looks, chosen by Flags.islandLiveLook (a switch later; "list" the
// default):
//   "list" layout B: slim rows, most urgent on top; a tap opens a row into a full card, Back returns
//   "hero" layout C: one big card and small cards beside it; a tap on a small card makes it the big one
// Every activity's keys act right there (pause, stop, skip, join, turn off...).
import QtQuick
import qs.qi.services
import qs.qi.rosa.services
import "../islandstyle.js" as ST
import "../notchhome/notchhome.js" as NH
import "../../../services" as QsSvc
import "../../../singletons" as QsSingletons
import "notchlive.js" as L
import "../dnd/dndlevels.js" as DL

Item {
    id: root
    objectName: "notchLive"
    property real u: 1
    property var hub: null             // rosa's island hub (downloads)
    readonly property var wantSize: L.size(u)
    property string lookOverride: ""   // tests
    readonly property string look: L.look(lookOverride || QsSingletons.Flags.islandLiveLook)
    readonly property color accent: QsSingletons.Theme.vermLit
    signal openPage(int page)
    // rosa's page sits 16 px in; this evens the island's margin to 22 all round, like Home
    transform: Translate { y: NH.FRAME_NUDGE }

    // what runs now, as plain data (tests hand in their own)
    property var srcOverride: null
    readonly property var src: srcOverride || ({
        // the island's own recorder (Extensions: scripts/screen-record.sh, rosa's Recorder) or the capture overlay's
        recording: { on: Recorder.active || CaptureState.recording, time: Recorder.active ? Recorder.clock : CaptureState.recording ? CaptureState.recordTime : "" },
        timer: { running: TimerState.running, firing: TimerState.firing, remainingMs: TimerState.remainingMs, totalMs: TimerState.totalMs,
                 paused: !TimerState.running && !TimerState.firing && TimerState.remainingAtPauseMs > 0, endsAt: TimerState.endsAtMs },
        focus: { on: PomodoroState.t.pomodoroRunning, running: PomodoroState.running, phase: PomodoroState.phase,
                 remainingMs: PomodoroState.remainingMs, totalMs: PomodoroState._phaseDurationMs(PomodoroState.phase), cycles: PomodoroState.cyclesCompleted },
        stopwatch: { running: StopwatchState.running, elapsedMs: StopwatchState.elapsedMs },
        music: { has: MprisState.hasPlayer, playing: MprisState.isPlaying, title: MprisState.trackTitle, artist: MprisState.trackArtist,
                 app: MprisState.identity, pos: MprisState.position, len: MprisState.length, art: MprisState.expandedArtUrl },
        meeting: QsSvc.Reminders.meeting,
        download: root.hub && root.hub.downloadPhase ? { phase: root.hub.downloadPhase, name: root.hub.downloadName || "", progress: -1 } : null,
        apps: ShelfState.activities,
        awake: { on: KeepAwake.enabled, minutesLeft: KeepAwake.remainingMinutes },
        night: { on: NightShift.enabled, temp: NightShift.temperature },
        dnd: QsSingletons.Flags.dnd === true,
        dndName: DL.level(QsSingletons.Flags.dndLevel).name, dndLine: DL.level(QsSingletons.Flags.dndLevel).line,
        tray: ShelfState.items.length
    })
    readonly property var list: L.build(src)
    // the rows follow the ids, so a ticking clock never rebuilds them
    property var ids: []
    onListChanged: { var n = list.map(a => a.id); if (JSON.stringify(n) !== JSON.stringify(ids)) ids = n }
    Component.onCompleted: ids = list.map(a => a.id)
    // keep the song's place moving while the page shows
    property bool watching: false
    readonly property bool wantWatch: visible && !srcOverride && MprisState.hasPlayer
    onWantWatchChanged: if (watching !== wantWatch) { watching = wantWatch; MprisState.watchPosition(watching) }
    Component.onDestruction: if (watching) MprisState.watchPosition(false)

    // one key pressed on an activity
    function act(a, key) {
        if (!a) return;
        switch (a.kind + ":" + key) {
        case "rec:stop": if (Recorder.active) Recorder.stop(); else CaptureState.send({ action: "stopRecord" }); break;
        case "timer:pause": TimerState.pause(); break;
        case "timer:play": TimerState.resume(); break;
        case "timer:cancel": TimerState.cancel(); break;
        case "ringing:dismiss": TimerState.dismissFiring(); break;
        case "focus:pause": PomodoroState.pause(); break;
        case "focus:play": PomodoroState.start(); break;
        case "focus:skip": PomodoroState.skip(); break;
        case "stopwatch:pause": case "stopwatch:play": StopwatchState.toggle(); break;
        case "stopwatch:reset": StopwatchState.reset(); break;
        case "music:pause": case "music:play": MprisState.togglePlaying(); break;
        case "music:next": MprisState.next(); break;
        case "meeting:join": if (a.link) Qt.openUrlExternally(a.link); break;
        case "download:open": case "tray:open": case "awake:open": root.openPage(a.page); break;
        // (no "app:open": rosa's widget detail page is gone, owner 2026-12-26)
        case "awake:off": KeepAwake.stop(); break;
        case "night:off": if (NightShift.enabled) NightShift.toggle(); break;
        case "dnd:off": QsSingletons.Flags.dnd = false; break;
        }
    }

    component T: Text { color: ST.C.text; font.pixelSize: ST.T.md * root.u; elide: Text.ElideRight; textFormat: Text.PlainText }

    Row {
        height: L.HEAD_H * root.u; spacing: 8 * root.u
        Text { anchors.verticalCenter: parent.verticalCenter; text: "\u{f0430}"; font.family: ST.ICON_FONT; font.pixelSize: 18 * root.u; color: root.accent }
        T { objectName: "liveTitle"; anchors.verticalCenter: parent.verticalCenter; text: "Live activities"; font.pixelSize: ST.T.xl * root.u; font.weight: Font.DemiBold }
        Rectangle { anchors.verticalCenter: parent.verticalCenter; visible: root.list.length > 0
            width: Math.max(22 * root.u, cnt.implicitWidth + 12 * root.u); height: 18 * root.u; radius: height / 2; color: QsSingletons.IslandTint.pill
            T { id: cnt; anchors.centerIn: parent; text: root.list.length; font.pixelSize: ST.T.sm * root.u; font.weight: Font.DemiBold } }
    }

    Item {
        id: body
        y: (L.HEAD_H + L.GAP) * root.u; width: parent.width; height: parent.height - y
        LiveList { id: listLook; anchors.fill: parent; visible: root.look === "list"; page: root; focus: visible }
        LiveHeroLook { id: heroLook; anchors.fill: parent; visible: root.look === "hero"; page: root }
        Column {
            anchors.centerIn: parent; spacing: 6 * root.u
            visible: root.list.length === 0
            Text { anchors.horizontalCenter: parent.horizontalCenter; text: "\u{f0430}"; font.family: ST.ICON_FONT; font.pixelSize: 30 * root.u; color: ST.C.textFaint }
            T { anchors.horizontalCenter: parent.horizontalCenter; text: "Nothing running"; font.pixelSize: ST.T.xl * root.u; font.weight: Font.DemiBold }
            T { anchors.horizontalCenter: parent.horizontalCenter; color: ST.C.textDim; text: "Timers, recordings, music and more show up here" }
        }
    }
    readonly property alias listView: listLook
    readonly property alias heroView: heroLook
}
