#!/usr/bin/env bash
# C3 (owner, 2026-12-23): services/Reminders.qml in a real Quickshell, with fake events and a fake
# notify-send (nothing reaches the desktop). A due reminder fires once; a restart does not repeat it;
# an event without a reminder, or one not yet due, stays quiet.
set -u
here="$(cd "$(dirname "$0")" && pwd)"
qs_root="$here/../.."
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
. "$(dirname "$0")/throwaway-home.inc"
mkdir -p "$tmp/services" "$tmp/modules/pill/Singletons" "$tmp/bin" "$tmp/state/yemi-shell"
cp "$qs_root/services/Reminders.qml" "$qs_root/services/reminders.js" "$qs_root/services/repeats.js" "$tmp/services/"
cat > "$tmp/services/OnlineCalendars.qml" <<'QML'
pragma Singleton
import QtQuick
import Quickshell
Singleton { property var events: [] }
QML
printf 'singleton Reminders 1.0 Reminders.qml\nsingleton OnlineCalendars 1.0 OnlineCalendars.qml\n' > "$tmp/services/qmldir"
cat > "$tmp/modules/pill/Singletons/Events.qml" <<'QML'
pragma Singleton
import QtQuick
import Quickshell
Singleton { property var events: [] }
QML
printf 'singleton Events 1.0 Events.qml\n' > "$tmp/modules/pill/Singletons/qmldir"
cat > "$tmp/bin/notify-send" <<SH2
#!/bin/sh
printf '%s\n' "\$*" >> "$tmp/sent.log"
# FAKE_SNOOZE=1: press "Snooze 5 min" on the Dentist reminder
case "\$*" in *Dentist*) [ "\${FAKE_SNOOZE:-}" = 1 ] && echo snooze ;; esac
exit 0
SH2
chmod +x "$tmp/bin/notify-send"
cat > "$tmp/shell.qml" <<'QML'
import QtQuick
import Quickshell
import "services" as S
import "modules/pill/Singletons" as P
ShellRoot {
    Component.onCompleted: {
        function pad(n) { return (n < 10 ? "0" : "") + n }
        var soon = new Date(Date.now() + 10 * 60000), later = new Date(Date.now() + 3 * 3600000);
        function iso(d) { return d.getFullYear() + "-" + pad(d.getMonth() + 1) + "-" + pad(d.getDate()) }
        function hm(d) { return pad(d.getHours()) + ":" + pad(d.getMinutes()) }
        var lastWeek = new Date(soon.getTime() - 7 * 86400000);
        P.Events.events = [{ id: 1, date: iso(soon), time: hm(soon), endTime: "", text: "Dentist", remind: 15 },
                           { id: 3, date: iso(lastWeek), time: hm(soon), endTime: "", text: "Weekly sync", remind: 15, repeat: "weekly" },
                           { id: 2, date: iso(soon), time: hm(soon), endTime: "", text: "No reminder", remind: -1 }];
        S.OnlineCalendars.events = [{ id: "c:u:1", date: iso(later), time: hm(later), endTime: "", text: "Later", remind: 15 }];
        S.Reminders.check();
    }
    Timer { interval: 3000; running: true; onTriggered: { S.Reminders.check(); console.log("RESULT done"); Qt.quit() } }
}
QML
run() { (cd "$tmp" && PATH="$tmp/bin:$PATH" XDG_STATE_HOME="$tmp/state" QT_QPA_PLATFORM=offscreen timeout 20 quickshell -p "$tmp/shell.qml" 2>&1 | sed -E 's/\x1b\[[0-9;]*m//g'); }
log="$(run)"
errors="$(printf '%s\n' "$log" | grep -E 'is not a type|ReferenceError|TypeError|is not defined|unavailable|failed to load' || true)"
[ -z "$errors" ] || { printf '%s\n' "$errors"; echo "DONE bad=1 (load errors)"; exit 1; }
sleep 0.5
bad=0
n="$(grep -c . "$tmp/sent.log" 2>/dev/null || echo 0)"
[ "$n" = "2" ] || { echo "expected 2 notifications (one a weekly repeat), got $n: $(cat "$tmp/sent.log" 2>/dev/null)"; bad=1; }
grep -q "Weekly sync" "$tmp/sent.log" 2>/dev/null || { echo "a repeating event did not remind this week"; bad=1; }
grep -qE "Dentist In (9|10) min" "$tmp/sent.log" 2>/dev/null || { echo "wrong notification: $(cat "$tmp/sent.log" 2>/dev/null)"; bad=1; }
[ -s "$tmp/state/yemi-shell/reminders-fired.json" ] || { echo "fired list not saved"; bad=1; }
run >/dev/null
sleep 0.5
n="$(grep -c . "$tmp/sent.log" 2>/dev/null || echo 0)"
[ "$n" = "2" ] || { echo "a restart repeated the reminder ($n sent)"; bad=1; }
grep -q "Snooze 5 min" "$tmp/sent.log" 2>/dev/null || { echo "no Snooze button on the reminder"; bad=1; }
# Snooze: a fresh state, the Dentist reminder snoozed, kept in the state file for later.
printf '{}' > "$tmp/state/yemi-shell/reminders-fired.json"
(cd "$tmp" && FAKE_SNOOZE=1 PATH="$tmp/bin:$PATH" XDG_STATE_HOME="$tmp/state" QT_QPA_PLATFORM=offscreen timeout 20 quickshell -p "$tmp/shell.qml" >/dev/null 2>&1)
sleep 0.5
grep -q '"snoozed":\[{"key":"1|' "$tmp/state/yemi-shell/reminders-fired.json" || { echo "snooze not kept: $(cat "$tmp/state/yemi-shell/reminders-fired.json")"; bad=1; }
echo "DONE bad=$bad"
[ "$bad" = 0 ]
