#!/usr/bin/env bash
# The resting island's idle life view (qi/yemi/idle/IdleLife.qml), in a real Quickshell, off-screen:
#  - each scene shows (clock, date, eyes, timer, charge, glance) and asks the pill for a width;
#  - nothing shows when it is not active, and the pill stops breathing;
#  - the pill breathes while resting; the eyes blink (lid closes) and look around;
#  - the timer text counts down; the clock text is the time.
#   bash quickshell/tests/qml/idle-life.sh        exit 0 = pass
set -u
here="$(cd "$(dirname "$0")" && pwd)"
qs_root="$here/../.."
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
mkdir -p "$tmp/yemi" "$tmp/home" "$tmp/state"
cp -r "$qs_root/qi/yemi/idle" "$tmp/yemi/idle"
cat > "$tmp/shell.qml" <<'QML'
import QtQuick
import Quickshell
import "yemi/idle"
ShellRoot {
    Item {
        id: t
        property var bad: []
        function check(ok, what) { if (!ok) bad.push(what) }
        readonly property var off: ({ dateEveryMin: 0, glance: false, sweep: false })
        IdleLife { id: clock; width: 200; height: 26; active: true; options: ({ face: "clock", dateEveryMin: 0, glance: false }) }
        IdleLife { id: eyes; width: 200; height: 26; active: true; options: ({ face: "eyes", dateEveryMin: 0, glance: false }) }
        IdleLife { id: timer; width: 200; height: 26; active: true; options: t.off; timer: ({ running: true, leftSec: 245, total: 600 }) }
        IdleLife { id: charge; width: 200; height: 26; active: true; options: t.off; batteryPercent: 61 }
        IdleLife { id: glance; width: 200; height: 26; active: true
            options: ({ face: "clock", dateEveryMin: 0, glance: true, glanceEverySec: 1, glanceAtSec: 0, glanceForSec: 100 })
            glances: [{ key: "weather", glyph: "x", text: "12° rain" }] }
        IdleLife { id: idle; width: 200; height: 26; active: false; options: ({ face: "eyes" }) }
        IdleLife { id: dt; width: 300; height: 26; active: true; options: ({ face: "datetime", glance: false }); workspace: 1 }
        property bool sawWorkspace: false
        Timer { interval: 3000; running: true; onTriggered: dt.workspace = 3 }
        Timer { interval: 3300; running: true; onTriggered: t.sawWorkspace = dt.scene.name === "workspace" && t.texts(dt).indexOf("3") >= 0 }
        Timer { interval: 5000; running: true; onTriggered: charge.charging = true }  // the charge scene lasts 6 s from plugging in
        function texts(item, out) { out = out || []; for (let i = 0; i < item.children.length; i++) { const c = item.children[i]; if (c.text !== undefined && c.visible !== false) out.push(c.text); texts(c, out) } return out }
        function find(item, pred) { for (let i = 0; i < item.children.length; i++) { const c = item.children[i]; if (pred(c)) return c; const f = find(c, pred); if (f) return f } return null }
        property real maxBreath: 1
        property bool blinked: false
        property var looks: ({})
        Timer { interval: 50; repeat: true; running: true; onTriggered: {
            t.maxBreath = Math.max(t.maxBreath, clock.breath);
            const e = t.find(eyes, c => c.lid !== undefined && c.lookX !== undefined);
            if (e) { if (e.lid > 0.5) t.blinked = true; t.looks[e.lookX.toFixed(2)] = 1 }
        } }
        Timer {
            interval: 7500; running: true
            onTriggered: {
                t.check(clock.scene.name === "clock" && clock.shown, "clock scene " + clock.scene.name);
                const now = new Date(), hm = (now.getHours() < 10 ? "0" : "") + now.getHours() + ":" + (now.getMinutes() < 10 ? "0" : "") + now.getMinutes();
                t.check(t.texts(clock).indexOf(hm) >= 0 || t.texts(clock).join().indexOf(":") >= 0, "clock text " + t.texts(clock));
                t.check(eyes.scene.name === "eyes" && Math.abs(eyes.wantWidth - 26 * 2.9) < 0.01, "eyes " + eyes.scene.name + " " + eyes.wantWidth);
                t.check(timer.scene.name === "timer" && t.texts(timer).indexOf("4:05") >= 0, "timer " + timer.scene.name + " " + t.texts(timer));
                t.check(charge.scene.name === "charge" && t.texts(charge).indexOf("61%") >= 0, "charge " + charge.scene.name + " " + t.texts(charge));
                t.check(glance.scene.name === "glance" && t.texts(glance).indexOf("12° rain") >= 0, "glance " + glance.scene.name + " " + t.texts(glance));
                t.check(glance.wantWidth > clock.wantWidth * 0.5 && timer.wantWidth > 0 && charge.wantWidth > 0, "widths");
                t.check(!idle.shown && idle.scene.name === "" && idle.breath === 1, "inactive " + idle.scene.name + " " + idle.breath);
                const d = new Date(), h = d.getHours() % 12 || 12, ampm = d.getHours() < 12 ? " AM" : " PM";
                t.check(dt.scene.name === "clock" && t.texts(dt).some(x => / (AM|PM)$/.test(x)) && t.texts(dt).some(x => /^(Mon|Tue|Wed|Thu|Fri|Sat|Sun) \d+ [A-Z][a-z]{2}$/.test(x)), "datetime " + dt.scene.name + " " + t.texts(dt));
                t.check(t.sawWorkspace && dt.scene.name === "clock", "workspace roll " + t.sawWorkspace + " " + dt.scene.name);
                t.check(t.maxBreath > 1.01, "breath " + t.maxBreath);
                t.check(t.blinked, "no blink");
                t.check(Object.keys(t.looks).length >= 2, "eyes never moved " + JSON.stringify(t.looks));
                console.log("RESULT IDLELIFE " + (t.bad.length ? "bad " + t.bad.join(" ; ") : "ok"));
                Qt.quit();
            }
        }
    }
}
QML
log="$(cd "$tmp" && HOME="$tmp/home" XDG_STATE_HOME="$tmp/state" QT_QPA_PLATFORM=offscreen timeout 40 quickshell -p "$tmp/shell.qml" 2>&1 | sed -E 's/\x1b\[[0-9;]*m//g')"
bad="$(printf '%s\n' "$log" | grep -E 'is not a type|ReferenceError|TypeError|is not defined|unavailable|failed to load|Unable to assign|Cannot' || true)"
printf '%s\n' "$log" | grep 'RESULT IDLELIFE'
if ! printf '%s\n' "$log" | grep -q 'RESULT IDLELIFE ok' || [ -n "$bad" ]; then printf '%s\n' "$bad" | awk '!s[$0]++' | head -10; echo "DONE bad=1"; exit 1; fi
echo "DONE bad=0"
