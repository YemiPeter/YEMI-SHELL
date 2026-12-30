// YEMI-Shell: what the closed island has to show now (show.js pick), its words (show.js data), and what its round keys do. One for the whole shell, in
// rosa's Island.qml; NotchShow.qml draws it on every screen. It only reads the services that are there already.
import QtQuick
import Quickshell
import Quickshell.Io
import qs.qi.rosa.services
import qs.qi.services as Native
import qs.services as QsSvc
import "../../../singletons" as QsSingletons
import "../extensions/extensions.js" as X
import "../notchevents" as Events
import "../notchevents/notchevents.js" as E
import "show.js" as S

Scope {
    id: feed
    required property var hub
    property alias news: news
    ShowNews { id: news; hub: feed.hub }

    readonly property var flags: QsSingletons.Flags
    function on(name) { return flags[name] !== "off" }
    readonly property var timer: feed.kept !== "" ? Timers.items.filter(t => t.id === feed.kept)[0] || Timers.soonest : Timers.soonest
    readonly property bool counts: !!timer && (timer.running || timer.id === kept && timer.left > 0)
    property string kept: ""                  // a timer paused on the island stays on it for a while, so that it can go on
    Timer { id: forget; interval: 300000; onTriggered: feed.kept = "" }
    property string hidden: ""                // a download put away with its X
    readonly property bool sharing: Native.MediaCaptureState.screenActive && !Recorder.active && IslandConfig.s("privacy")
    readonly property var going: ({
        kind: hub.kind, music: hub.miniMedia, held: QsSvc.NetEvents.holding && !QsSvc.BarSpeech.quiet("net"),
        vpn: hub.kind === "net" && !!QsSvc.NetEvents.last && /^vpn/.test(QsSvc.NetEvents.last.kind), alarm: Timers.items.some(t => t.ringing && t.id === "native-alarm"),
        meeting: on("islandRestMeeting") && QsSvc.Reminders.meeting !== null, pomodoro: on("islandRestPomodoro") && QsSvc.TimerService.pomodoroRunning,
        timer: on("islandRestTimer") && counts && timer.id !== "stopwatch", stopwatch: on("islandRestStopwatch") && counts && timer.id === "stopwatch",
        record: on("islandRestRecord") && Recorder.active, sharing: sharing, miccam: Native.MicCam.shown && IslandConfig.s("privacy") && !Recorder.active,
        hot: QsSvc.Heat.hot, progress: Native.Progress.shown && Native.Progress.job.name !== hidden, printing: IslandConfig.on("print") && Printing.jobs.length > 0,
        dnd: on("islandRestDnd") && Dnd.resting, awake: on("islandRestAwake") && Native.KeepAwake.resting, waiting: on("islandRestWaiting") && Native.Waiting.resting,
        clock: flags.islandShowsTime && on("islandRestClock") && IslandConfig.on("clock") && (hub.kind === "clock" || hub.kind === "") })
    readonly property string kind: pretend !== "" ? pretend : S.pick(going)
    readonly property var alive: pretend !== "" ? [pretend] : S.alive(going)
    // its words; null for the moment in which it is over but still called: the design keeps the last ones while it leaves
    readonly property var info: { const s = pretend !== "" && pretendWith ? pretendWith : source(kind); return s ? S.data(kind, s) : null }

    // the messages waiting stay as long as services/Waiting.qml says, counted from when they are really there to be seen
    readonly property bool waits: kind === "waiting"
    onWaitsChanged: Native.Waiting.onIsland(waits)

    // a pretend one, for the tests and the films
    property string pretend: ""
    property var pretendWith: null
    signal acted(string kind, string key)

    SystemClock { id: tick; precision: SystemClock.Minutes }
    readonly property string home: Quickshell.env("HOME")
    readonly property var langs: ({ EN: "English", US: "English", GB: "English", RU: "Russian", UA: "Ukrainian", DE: "German", FR: "French", PL: "Polish", ES: "Spanish", IT: "Italian", PT: "Portuguese" })

    // what a message was about, kept until the next one of its kind: the hub forgets it a moment later
    property var app: null
    property int size: 0
    Connections { target: feed.hub
        function onFlashed(kind) {
            if (kind === "fail") feed.app = feed.hub.launch && feed.hub.launchPhase === "bad" ? { id: feed.hub.launch.id, name: feed.hub.launch.name } : null;
            if (kind === "download") { feed.size = 0; weigh.command = ["stat", "-c", "%s", feed.hub.downloadPath]; weigh.running = true }
        } }
    Process { id: weigh; stdout: StdioCollector { onStreamFinished: feed.size = +this.text || 0 } }

    function source(k) {
        const h = hub, N = QsSvc.NetEvents, now = tick.date;
        switch (k) {
        case "clock": return { now: now, next: S.next(QsSvc.Reminders.allEvents(), now), hour: now.getMinutes() === 0 };
        case "timer": return !timer ? null : { left: Timers.left(timer), total: timer.total, label: timer.id === "yemi-shell" ? "" : timer.label, paused: !timer.running };
        case "stopwatch": { const l = QsSvc.QuickTools.laps; return { ms: Native.StopwatchState.elapsedMs, paused: !Native.StopwatchState.running, laps: l.length, lapAt: l.length ? l[0].at : 0 } }
        case "pomodoro": { const t = QsSvc.TimerService; return { left: t.remainingSeconds, total: t.phaseTime, phase: t.currentPhase, paused: t.pomodoroPaused, done: t.completedCycles, rounds: t.cyclesBeforeLongBreak } }
        case "meeting": { const m = QsSvc.Reminders.meeting; return m ? { at: m.startMs, now: now.getTime(), title: m.title, link: m.link } : null }
        case "record": return { secs: Recorder.elapsed, paused: Recorder.paused };
        case "miccam": { const i = Native.MicCam.info; return { app: i.app, cam: i.cam, mic: i.mic, muted: QsSvc.Audio.micMuted } }
        case "progress": return Native.Progress.job;
        case "dnd": return { held: Dnd.held };
        case "awake": return { left: Native.KeepAwake.restLeft, total: Native.KeepAwake.restTotal, end: Native.KeepAwake.restEnd };
        case "hot": return { temp: QsSvc.Heat.temp, rpm: QsSvc.Heat.rpm };
        case "timerdone": { const t = Timers.items.filter(x => x.ringing)[0]; return !t ? null : { label: t.id === "yemi-shell" ? "" : t.label, total: t.total } }
        case "alarm": return Native.AlarmState.alarms.filter(a => a.id === Native.AlarmState.firingAlarmId).map(a => ({ label: a.label, days: a.repeatDays, hour: a.hour, minute: a.minute }))[0] || null;
        case "reminder": return Reminders.ringing || null;
        case "call": { const c = h.call; return !c ? null : { name: c.name, app: c.app, live: h.callState === "live", text: h.callClock, letter: String(c.name || "?").charAt(0).toUpperCase(), pic: c.image || "" } }
        case "shot": return { path: h.shotPath, home: home };
        case "downloaded": return { path: h.downloadPath, home: home, size: size };
        case "command": return h.kind === "done" ? { ok: true, secs: -1, line: h.flashText } : { ok: h.cmd.ok, secs: h.cmd.secs, code: h.cmd.code, line: h.cmd.line, win: h.cmd.win };
        case "printing": return { jobs: Printing.jobs.length, printer: Printing.selected, id: Printing.jobs.length ? Printing.jobs[0].id : "" };
        case "updates": return { count: Events.EventMemory.updateCount, line: Events.EventMemory.updateLine };
        case "recorded": return news.recorded || {};
        case "crash": return app ? app : { text: h.flashText };
        case "tray": return { count: Native.ShelfState.items.length };
        case "caps": return { on: Keyboard.caps };
        case "keys": { const c = Keyboard.code.toUpperCase(); return { code: c, name: langs[c] || c } }
        case "route": return { name: h.flashText, kind: h.flashGlyph === "󰋋" ? "phones" : "speaker" };
        case "peri": return { pct: h.flashFraction >= 0 ? h.flashFraction * 100 : Peripherals.percent, kind: h.flashGlyph === "󰍽" ? "mouse" : h.flashGlyph === "󰌌" ? "keyboard" : "other" };
        case "wall": return { busy: h.wallBusy };
        case "weather": return Object.assign({ temp: Weather.temp }, h.skyInfo);
        case "away": return { name: Native.ProfileState.displayName, count: Events.EventMemory.awayTotal, events: S.today(QsSvc.Reminders.allEvents(), now).length, now: now };
        case "wifi": return N.last || { kind: "disconnected" };
        case "vpn": return { on: !!N.last && N.last.kind === "vpnOn" };
        case "bluetooth": { const d = QsSvc.BtEvents.last; return { on: QsSvc.BtEvents.lastOn, device: d, look: d ? d.kind : "" } }
        case "waiting": return { count: Native.Waiting.count };
        case "usb": return news.usb || {};
        case "sharing": return { app: Native.MediaCaptureState.screenApps[0] || "" };
        case "screen": return news.screen || {};
        }
        return {};
    }

    function run(list) { Quickshell.execDetached(list) }
    function open(path) { if (path) run([Quickshell.shellPath("scripts/open-with.py"), path]) }
    function away() { hub.dismiss() }         // a message has done its work
    // A round key, pressed. pretend ones do nothing at all.
    function act(k, key) {
        acted(k, key);
        if (pretend !== "") return;
        const h = hub, T = QsSvc.TimerService, t = timer;
        switch (k + " " + key) {
        case "timer pause": kept = t.id; forget.restart(); Timers.toggle(t.id); break;
        case "timer start": Timers.toggle(t.id); kept = ""; break;
        case "timer plus": Timers.nudge(t.id, 60); break;
        case "timer x": kept = ""; Timers.cancel(t.id); break;
        case "stopwatch pause": kept = "stopwatch"; forget.restart(); Native.StopwatchState.stop(); break;
        case "stopwatch start": Native.StopwatchState.start(); kept = ""; break;
        case "stopwatch lap": QsSvc.QuickTools.laps = X.addLap(QsSvc.QuickTools.laps, Native.StopwatchState.elapsedMs); break;
        case "pomodoro pause": case "pomodoro start": T.pause(); break;
        case "pomodoro skip": T.skip(); break;
        case "meeting join": Qt.openUrlExternally(QsSvc.Reminders.meeting.link); break;
        case "record pause": case "record start": Recorder.hold(); break;
        case "record stop": Recorder.stop(); break;
        case "miccam mute": QsSvc.Audio.toggleMicMute(); break;
        case "progress x": hidden = Native.Progress.job.name; break;
        case "dnd off": Dnd.turnOff(); break;
        case "awake off": Native.KeepAwake.turnOff(); break;
        case "timerdone plus": for (const x of Timers.items) if (x.ringing) { Timers.snooze(x.id, 60); break } break;
        case "timerdone x": Timers.dismissAll(); break;
        case "alarm later": Native.AlarmState.snoozeFiringAlarm(10); break;
        case "alarm x": Native.AlarmState.dismissFiringAlarm(); break;
        case "reminder check": Reminders.finishRing(); break;
        case "reminder later": Reminders.snoozeRing(10); break;
        case "call take": h.acceptCall(); break;
        case "call hang": if (h.callState === "live") h.endCall(); else h.declineCall(); break;
        case "shot copy": run(["sh", "-c", 'wl-copy --type image/png < "$1"', "sh", h.shotPath]); away(); break;
        case "shot pen": run(E.editCommand(h.shotPath)); away(); break;
        case "downloaded folder": open(String(h.downloadPath).split("/").slice(0, -1).join("/")); away(); break;
        case "command go": h.focusWindow(h.cmd.win); away(); break;
        case "printing x": if (Printing.jobs.length) Printing.cancel(Printing.jobs[0].id); break;
        case "updates down": run(E.UPDATE_CMD); away(); break;
        case "recorded play": open(news.recorded.path); away(); break;
        case "recorded folder": open(news.recorded.path.split("/").slice(0, -1).join("/")); away(); break;
        case "crash retry": if (app) run(["setsid", "gtk-launch", app.id]); away(); break;
        case "usb folder": run(["python3", Quickshell.shellPath("scripts/usb-sticks.py"), "open", news.usb.dev]); away(); break;
        case "usb eject": news.eject(); break;
        case "sharing stop": run(["python3", Quickshell.shellPath("scripts/stop-share.py")]); break;
        case "screen extend": case "screen mirror": news.useScreen(key); away(); break;
        }
    }
    // A press beside the keys that does something of its own; false: the island opens as it always does.
    function press(k, what) {
        if (what === "") return false;
        if (pretend !== "") { acted(k, what); return true }
        if (what === "join") { if (!QsSvc.Reminders.meeting) return false; act("meeting", "join") }
        else if (what === "go") { if (!hub.cmd.win || hub.kind !== "cmd") return false; act("command", "go") }
        else if (what === "file") { open(k === "shot" ? hub.shotPath : k === "recorded" ? news.recorded.path : hub.downloadPath); away() }
        else return false;
        return true;
    }
}
