#!/usr/bin/env bash
# The island's Extensions page (qi/yemi/extensions/Extensions.qml; owner, 2026-12-25, in place of rosa's
# Command Center): it loads against the real shell, shows the 26 icons in order, a tool icon opens the
# tool on its own (header with a back key, its card; the row steps away), back returns to the row, every tool loads, the stopwatch and
# timer run, notes are kept (in a throwaway home), Do Not Disturb flips Flags.dnd (in a throwaway state
# folder), Clipboard asks for its page and Stats for Home's stats view, Pomodoro's Focus + saves a longer focus
# that the timer uses, and the Timer starts the minutes set on it. Checks that rosa's page 8 is the Extensions page (patch
# rosaextensions). SHOT=<dir> saves a picture of the row and of each tool there.
#   bash quickshell/tests/qml/extensions.sh        exit 0 = pass
set -u
here="$(cd "$(dirname "$0")" && pwd)"
qs_root="$(cd "$here/../.." && pwd)"
tmp="$(mktemp -d)"
. "$(dirname "$0")/throwaway-home.inc"
trap 'rm -rf "${tmp:?}"' EXIT
cp -a "$qs_root/." "$tmp/"
mkdir -p "$tmp/state" "$tmp/home/.config/yemi-shell/core"
cat > "$tmp/shell.qml" <<'QML'
import QtQuick
import Quickshell
import qs.qi.services
import qs.qi.ui.topbar.statusarea.notifcenter
import "singletons" as QsS
import "qi/yemi/dnd"
import "qi/yemi/extensions" as EX
import "qi/yemi/extensions/extensions.js" as X
ShellRoot {
    FloatingWindow {
        id: win
        implicitWidth: X.size("timer", 1).width; implicitHeight: X.size("timer", 1).height
        color: "#17181b"
        Rectangle { id: shot; width: ext.wantSize.width; height: ext.wantSize.height; color: "#17181b"
            EX.Extensions { id: ext; x: 22; y: 22; width: parent.width - 44; height: parent.height - 44
                onOpenPage: p => root.asked = p; onToolTaken: root.taken++
                onOpenView: (p, v) => root.view = p + "/" + v }
        }
    }
    id: root
    GameLevel { id: gameLevel }
    property int asked: -1
    property int taken: 0
    property string view: ""
    function find(item, name) {
        if (!item) return null;
        if (item.objectName === name) return item;
        var kids = item.children || [];
        if (item.contentItem && kids.indexOf(item.contentItem) < 0) kids = kids.concat([item.contentItem]);
        for (var i = 0; i < kids.length; i++) { var f = find(kids[i], name); if (f) return f; }
        return null;
    }
    function snap(name) {
        var d = Quickshell.env("SHOT");
        if (d) shot.grabToImage(r => r.saveToFile(d + "/" + name + ".png"));
    }
    property var bad: []
    // which of a plain, a favourite's and an urgent notification pop up at this level
    function lets(want) {
        NotifService.dndEnabled = true;
        var got = [["Mail", 1], ["Tolu", 1], ["Mail", 2]].map(n => NotifService.passesDnd({ appName: "App", summary: n[0], urgency: n[1], hints: {} }) ? 1 : 0).join("");
        if (got !== want) bad.push("level " + QsS.Flags.dndLevel + " let through " + got);
        NotifService.dndEnabled = false;
    }
    property int step: 0
    readonly property var tools: ["record", "color", "pomodoro", "timer", "alarm", "stopwatch", "calc", "notes", "night", "dnd"]
    readonly property var tested: ["stopwatch", "dnd", "notes", "timer", "alarm"]
    // one thing per tick, so a picture is never taken half-way through a change
    property var steps: [
        () => {
            if (JSON.stringify(ext.order) !== JSON.stringify(X.ORDER)) bad.push("order " + ext.order);
            if (ext.order.length !== 26) bad.push("count " + ext.order.length);
            if (!find(ext, "extIcon-record")) bad.push("no record icon");
            if (find(ext, "extToolCard").visible) bad.push("tool card at rest");
            if (ext.wantSize.height !== X.size("", 1).height) bad.push("rest height " + ext.wantSize.height);
        },
        () => snap("row"),
        () => { var r = find(ext, "extRow"); r.contentX = r.contentWidth - r.width; },
        () => snap("row-end"),
        () => { find(ext, "extRow").contentX = 0; },
        () => ext.choose("stopwatch"),
        () => {
            if (!find(ext, "extToolCard").visible) bad.push("stopwatch card hidden");
            if (!find(ext, "extHead").visible) bad.push("no back header");
            if (find(ext, "extHeadTitle").text !== "Stopwatch") bad.push("header " + find(ext, "extHeadTitle").text);
            if (ext.wantSize.height !== X.size("stopwatch", 1).height) bad.push("tool height " + ext.wantSize.height);
            StopwatchState.reset(); StopwatchState.start();
        },
        () => {
            if (!(StopwatchState.elapsedMs > 300)) bad.push("stopwatch not running " + StopwatchState.elapsedMs);
            if (!find(ext, "extTool-stopwatch")) bad.push("stopwatch tool missing");
            snap("tool-stopwatch");
        },
        () => { if (find(ext, "extRowView").visible) bad.push("row still shows under a tool"); StopwatchState.stop(); StopwatchState.reset(); find(ext, "extBack").pressed(); },
        () => {
            if (ext.openKey !== "") bad.push("back did not close");
            if (!find(ext, "extRowView").visible) bad.push("row not back");
            if (ext.wantSize.height !== X.size("", 1).height) bad.push("height after back " + ext.wantSize.height);
            ext.toolRequest = "timer";     // a press on the island just after the timer rang
        },
        () => {
            if (ext.openKey !== "timer" || root.taken !== 1) bad.push("asked for the timer: " + ext.openKey + " " + root.taken);
            ext.toolRequest = ""; ext.back(); ext.choose("clipboard");
        },
        () => ext.choose("stats"),
        () => { if (root.view !== "0/stats") bad.push("Stats icon asked for " + root.view) },
        () => { if (root.asked !== 7) bad.push("clipboard page " + root.asked); ext.choose("awake"); },
        () => { if (root.asked !== 12) bad.push("stay awake page " + root.asked); QsS.Flags.dnd = false; ext.choose("dnd"); },
        () => find(ext, "extDndKey").pressed(),
        () => { if (QsS.Flags.dnd !== true) bad.push("dnd not on"); snap("tool-dnd"); },
        // levels: Game mode turns the game switch on, another level turns it off, off goes back to the plain level
        () => find(ext, "extDnd-game").pressed(),
        () => { if (QsS.Flags.dndLevel !== "game" || !QsS.Flags.dnd || !GameMode.enabled) bad.push("game level " + QsS.Flags.dndLevel + GameMode.enabled); snap("tool-dnd-game"); },
        // the real notification rule, with sample notifications (nothing is sent)
        // (one level a tick: the settings file's object lags when written twice in one)
        () => { QsS.Flags.islandFavourites = ["Tolu"]; QsS.Flags.dndLevel = "quiet" },
        () => { lets("111"); QsS.Flags.dndLevel = "dnd" },
        () => { lets("011"); QsS.Flags.dndLevel = "silent" },
        () => { lets("000"); QsS.Flags.dndLevel = "game" },
        () => { lets("001") },
        () => find(ext, "extDnd-silent").pressed(),
        () => { if (QsS.Flags.dndLevel !== "silent" || GameMode.enabled) bad.push("silence " + QsS.Flags.dndLevel + GameMode.enabled); GameMode.toggle() },
        () => { if (QsS.Flags.dndLevel !== "game" || !QsS.Flags.dnd) bad.push("gameMode command"); find(ext, "extDndKey").pressed() },
        () => { if (QsS.Flags.dnd || GameMode.enabled || QsS.Flags.dndLevel !== "dnd") bad.push("off left " + QsS.Flags.dndLevel + GameMode.enabled) },
        // alarm: set one for weekday mornings, it lists, switches off and on, rings until dismissed, snoozes and goes
        () => ext.choose("alarm"),
        () => { var p = find(ext, "extTool-alarm"); find(ext, "extAlarmMinute").moved(35); find(ext, "extAlarmDay-1").toggle(); find(ext, "extAlarmDay-2").toggle()
                snap("tool-alarm-set"); if (p.minute !== 35 || p.repeatDays.length !== 2) bad.push("alarm picks") },
        () => { find(ext, "extAlarmSet").pressed(); var n = new Date(); AlarmState.addAlarm(n.getHours(), n.getMinutes(), "", []) },
        () => { if (AlarmState.alarms.length !== 2) bad.push("alarms " + AlarmState.alarms.length); if (!find(ext, "extAlarmSwitch")) bad.push("no alarm row")
                var a = AlarmState.alarms[0]; if (a.hour !== 7 || a.minute !== 35 || a.repeatDays.length !== 2) bad.push("saved " + JSON.stringify(a))
                AlarmState._lastLook = 0; AlarmState._checkAlarms() },
        () => { if (AlarmState.firingAlarmId === "" || AlarmState.alarms[1].enabled) bad.push("once alarm did not ring"); snap("tool-alarm") },
        () => {}, () => {}, () => {},
        () => { AlarmState.snoozeFiringAlarm(5) },
        () => { if (AlarmState.firingAlarmId !== "" || AlarmState.alarms.length !== 3 || !AlarmState.alarms[2].snoozed) bad.push("snooze")
                AlarmState._checkAlarms(Date.now() + 5 * 60000) },
        () => { if (AlarmState.firingAlarmId.indexOf("snooze") !== 0 || AlarmState.alarms.length !== 2) bad.push("snoozed alarm " + AlarmState.firingAlarmId)
                AlarmState.dismissFiringAlarm(); AlarmState.removeAlarm(AlarmState.alarms[1].id) },
        () => { if (AlarmState.alarms.length !== 1) bad.push("remove") },
        () => { QsS.Flags.dnd = false; ext.choose("notes"); },
        () => { var n = NotesState.notes.length; NotesState.addNote("Buy milk"); if (NotesState.notes.length !== n + 1) bad.push("note not added"); },
        () => snap("tool-notes"),
        () => { ext.choose("timer"); TimerState.start(5 * 60000); },
        () => { if (!TimerState.running) bad.push("timer not running"); snap("tool-timer"); },
        () => TimerState.cancel(),
        // Pomodoro lengths are the owner's: + on Focus saves 30 min and the timer uses it
        () => { QsS.Flags.pomodoroFocus = 25; ext.choose("pomodoro") },
        () => { var st = find(ext, "extPomoFocus"); if (!st) { bad.push("no focus stepper"); return }
                st.up() },
        () => { if (QsS.Flags.pomodoroFocus !== 30) bad.push("focus step " + QsS.Flags.pomodoroFocus);
                if (PomodoroState.t.focusTime !== 1800) bad.push("timer focus " + PomodoroState.t.focusTime);
                QsS.Flags.pomodoroFocus = 25 },
        // the Timer starts the minutes set with − and +
        () => { ext.choose("timer") },
        () => { var p = find(ext, "extTool-timer"); p.minutes = 7; find(ext, "extTimerKey").pressed() },
        () => { if (!TimerState.running || Math.round(TimerState.totalMs / 60000) !== 7) bad.push("custom timer " + TimerState.totalMs); TimerState.cancel() },
    ]
    Timer {
        interval: 500; running: true; repeat: true
        onTriggered: {
            var s = step++;
            if (s < steps.length) { steps[s](); return; }
            // every other tool loads; a picture of each
            var i = s - steps.length, t = Math.floor(i / 2);
            if (t < tools.length) {
                if (tested.indexOf(tools[t]) >= 0) return;
                if (i % 2 === 0) ext.openKey = tools[t];
                else {
                    if (!find(ext, "extTool-" + tools[t])) bad.push("tool " + tools[t] + " missing");
                    snap("tool-" + tools[t]);
                }
                return;
            }
            console.log("RESULT EXTENSIONS " + (bad.length ? bad.join("; ") : "ok"));
            Qt.quit();
        }
    }
}
QML
# stand-ins, so nothing real is changed and nothing is heard: each writes down that it was called
mkdir -p "$tmp/bin" "$tmp/run"
for c in hyprctl powerprofilesctl canberra-gtk-play paplay systemctl; do
    printf '#!/bin/sh\necho "%s $*" >> "%s/calls"\n[ "$1" = get ] && echo power-saver\nexit 0\n' "$c" "$tmp" > "$tmp/bin/$c"; chmod +x "$tmp/bin/$c"
done
log="$(cd "$tmp" && PATH="$tmp/bin:$PATH" XDG_RUNTIME_DIR="$tmp/run" HOME="$tmp/home" XDG_STATE_HOME="$tmp/state" QT_QPA_PLATFORM=offscreen timeout 90 quickshell -p "$tmp/shell.qml" 2>&1 | sed -E 's/\x1b\[[0-9;]*m//g')"
errors="$(printf '%s\n' "$log" | grep -E 'extensions/' | grep -E 'is not a type|ReferenceError|TypeError|is not defined|unavailable|Unable to assign|Cannot assign|Cannot read' || true)"
fail=0
if [ -n "$errors" ]; then printf 'errors:\n%s\n' "$errors"; fail=1; fi
if ! printf '%s\n' "$log" | grep -q 'RESULT EXTENSIONS ok'; then
    printf '%s\n' "$log" | grep 'RESULT EXTENSIONS' || printf '%s\n' "$log" | tail -25
    fail=1
fi
[ "$(grep -c '^canberra-gtk-play' "$tmp/calls")" -ge 3 ] || { echo "an alarm does not keep ringing"; fail=1; }
grep -q 'powerprofilesctl set performance' "$tmp/calls" && [ "$(grep '^powerprofilesctl set' "$tmp/calls" | tail -1)" = "powerprofilesctl set power-saver" ] \
  || { echo "Game mode did not put the power mode back"; fail=1; }
d="$qs_root/qi/rosa/overlays/IslandDashboard.qml"
grep -qF 'YEMI-Shell: Extensions page' "$d" \
  && grep -qF '{key:"widgets",page:8,view:"",icon:"grid",label:"Extensions"}' "$d" \
  || { echo "rosa is not patched for the Extensions page (run qi/tools/qi-yemi.py)"; fail=1; }
[ "$fail" = 0 ] && echo "PASS extensions" || { echo "FAIL extensions"; exit 1; }
