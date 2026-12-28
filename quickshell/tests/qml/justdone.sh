#!/usr/bin/env bash
# qi/services/JustDone.qml with stand-in timers: what finished a moment ago, for a press on the resting island. The timer when
# it rings and again once silenced, the stopwatch, a Pomodoro part, a recording; starting one again forgets it; an alarm
# clock does not count; it ends by itself (sped up here).   bash quickshell/tests/qml/justdone.sh   exit 0 = pass
set -u
here="$(cd "$(dirname "$0")" && pwd)"; qs_root="$here/../.."
tmp="$(mktemp -d)"; trap 'rm -rf "${tmp:?}"' EXIT
. "$(dirname "$0")/throwaway-home.inc"
mkdir -p "$tmp/qi/services" "$tmp/qi/rosa/services" "$tmp/qi/yemi/notchrest"
cp "$qs_root/qi/services/JustDone.qml" "$tmp/qi/services/"
sed 's/var FINISHED_MS = 30000/var FINISHED_MS = 900/' "$qs_root/qi/yemi/notchrest/notchrest.js" > "$tmp/qi/yemi/notchrest/notchrest.js"
one() { printf 'pragma Singleton\nimport QtQuick\nimport Quickshell\nSingleton { %s }\n' "$2" > "$tmp/qi/$1.qml"; }
one rosa/services/Timers 'property var items: []'
one rosa/services/Recorder 'property bool active: false'
one services/StopwatchState 'property bool running: false; property real elapsedMs: 0'
one services/PomodoroState 'property var t: ({ pomodoroRunning: false }); property string phase: "work"'
cat > "$tmp/shell.qml" <<'QML'
import QtQuick
import Quickshell
import qs.qi.services
import qs.qi.rosa.services
ShellRoot {
    id: root
    property var bad: []
    property int i: 0
    function is(want, when) { if (JustDone.what !== want) bad.push(when + ": \"" + JustDone.what + "\""); }
    readonly property var steps: [
        () => { is("", "nothing yet"); Timers.items = [{ id: 1, running: true, ringing: false }]; },
        () => { is("", "still running"); Timers.items = [{ id: 1, running: false, ringing: true }]; },
        () => { is("timer", "ringing"); JustDone.what = ""; Timers.items = []; },
        () => { is("timer", "silenced"); Timers.items = [{ id: 2, running: true, ringing: false }]; },
        () => { is("", "a new timer"); Timers.items = []; },
        () => { is("", "cancelled"); Timers.items = [{ id: "native-alarm", running: false, ringing: true }]; },
        () => { is("", "an alarm clock"); Timers.items = []; StopwatchState.running = true; StopwatchState.elapsedMs = 500; },
        () => { StopwatchState.running = false; },
        () => { is("stopwatch", "stopped"); Recorder.active = true; },
        () => { Recorder.active = false; },
        () => { is("record", "recorded"); JustDone.what = ""; PomodoroState.t = { pomodoroRunning: true }; },
        () => { is("", "a Pomodoro begins"); PomodoroState.phase = "break"; },
        () => { is("pomodoro", "a part ended"); JustDone.what = ""; PomodoroState.t = { pomodoroRunning: false }; },
        () => { is("", "a Pomodoro stopped"); JustDone.preview("timer"); is("timer", "pretend"); },
        () => {}, () => {}, () => {}, () => {}, () => {}, () => {}, () => {},
        () => is("", "it ends by itself")
    ]
    Timer { interval: 150; repeat: true; running: true; onTriggered: {
        if (root.i < root.steps.length) root.steps[root.i++]();
        else { console.log("RESULT JUSTDONE " + (root.bad.length ? root.bad.join("; ") : "ok")); Qt.quit(); } } }
}
QML
log="$(cd "$tmp" && QT_QPA_PLATFORM=offscreen timeout 30 quickshell -p "$tmp/shell.qml" 2>&1)"
printf '%s\n' "$log" | grep -q 'RESULT JUSTDONE ok' && echo "PASS justdone" || { printf '%s\n' "$log" | tail -12; echo "FAIL justdone"; exit 1; }
