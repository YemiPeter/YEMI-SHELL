pragma Singleton
// YEMI-Shell (not from Quickintosh): what finished a moment ago (owner, 2026-12-27). A press on the resting island opens Home,
// but for 30 seconds after a timer rang, a Pomodoro part ended, the stopwatch stopped or a recording was saved it opens that
// tool. `what` is its key (notchrest.js FINISHED) or "". preview(key) pretends: qs ipc ... call rosaIsland finished timer
import QtQuick
import Quickshell
import qs.qi.rosa.services
import "../yemi/notchrest/notchrest.js" as R
Singleton {
    id: root
    property string what: ""
    function mark(key) { root.what = key; over.restart(); }
    function forget(key) { if (root.what === key) root.what = ""; }
    function preview(key) { if (R.FINISHED.indexOf(key) >= 0) root.mark(key); else root.what = ""; return root.what; }
    Timer { id: over; interval: R.FINISHED_MS; onTriggered: root.what = "" }

    // from the ring, and again from the moment it is silenced
    readonly property bool ringing: Timers.items.some(t => t.ringing && t.id !== "native-alarm")
    onRingingChanged: root.mark("timer")
    readonly property bool counting: Timers.items.some(t => t.running && t.id !== "stopwatch")
    onCountingChanged: if (root.counting) root.forget("timer")
    readonly property bool watching: StopwatchState.running
    onWatchingChanged: { if (root.watching) root.forget("stopwatch"); else if (StopwatchState.elapsedMs > 0) root.mark("stopwatch"); }
    readonly property bool recording: Recorder.active
    onRecordingChanged: { if (root.recording) root.forget("record"); else root.mark("record"); }
    property bool wasOn: false
    readonly property string part: PomodoroState.t.pomodoroRunning ? PomodoroState.phase : ""
    onPartChanged: { if (root.part !== "" && root.wasOn) root.mark("pomodoro"); root.wasOn = root.part !== ""; }
}
