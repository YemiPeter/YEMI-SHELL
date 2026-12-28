#!/usr/bin/env bash
# The island's Stay awake page (qi/yemi/notchawake/NotchAwake.qml; owner, 2026-12-25): it loads against the real
# shell, with the idle switch swapped for the test stand-in (tests/qml/fakes/services/IdleInhibitor.qml), so the
# real computer's sleep is never touched, and a throwaway state folder. Look A (ruler, the default) off and on;
# the ruler and quick times pick a time; while on, a new time restarts it; B (dial) and C (cup) show the same
# state; the cup drains with the time. The keep-awake switch (qi/services/KeepAwake.qml) counts today's time
# and turns and keeps them in awake-today.json. Every Stay awake card (Widget Strip, Extensions, Live
# activities) opens this page. Checks that rosa's page 12 is this page (patch rosaawake).
# SHOT=<dir> saves pictures there.
#   bash quickshell/tests/qml/notchawake.sh        exit 0 = pass
set -u
here="$(cd "$(dirname "$0")" && pwd)"
qs_root="$(cd "$here/../.." && pwd)"
tmp="$(mktemp -d)"
. "$(dirname "$0")/throwaway-home.inc"
trap 'rm -rf "${tmp:?}"' EXIT
cp -a "$qs_root/." "$tmp/"
cp "$qs_root/tests/qml/fakes/services/IdleInhibitor.qml" "$tmp/services/IdleInhibitor.qml"   # never the real switch
mkdir -p "$tmp/state"
cat > "$tmp/shell.qml" <<'QML'
import QtQuick
import Quickshell
import qs.qi.services
import "qi/yemi/notchawake" as NA
import "qi/yemi/notchawake/notchawake.js" as A
ShellRoot {
    id: root
    FloatingWindow {
        implicitWidth: A.WIDTH; implicitHeight: A.HEIGHT
        color: "#17181b"
        Rectangle { id: shot; width: A.WIDTH; height: A.HEIGHT; color: "#17181b"
            NA.NotchAwake { id: page; x: 22; y: 16; width: A.WIDTH - 44; height: A.HEIGHT - 44
                fake: ({ on: false, indefinite: false, remainingMs: 0, totalMs: 0, todayMs: 0, sessions: 0 }) }
        }
    }
    function find(item, name) {
        if (!item) return null;
        if (item.objectName === name) return item;
        var kids = item.children || [];
        for (var i = 0; i < kids.length; i++) { var f = find(kids[i], name); if (f) return f; }
        return null;
    }
    function snap(name) { var d = Quickshell.env("SHOT"); if (d) shot.grabToImage(r => r.saveToFile(d + "/" + name + ".png")); }
    readonly property var onState: ({ on: true, indefinite: false, remainingMs: 2652000, totalMs: 3600000, todayMs: 135 * 60000, sessions: 3 })
    property var bad: []
    property int step: 0
    property var steps: [
        () => {
            if (page.look !== "ruler") bad.push("default look " + page.look);
            if (find(page, "awakeBig").text !== "45 min") bad.push("off big " + find(page, "awakeBig").text);
            if (!find(page, "awakeStart")) bad.push("no Start when off");
        },
        () => snap("awake-ruler-off"),
        () => { find(page, "awakeRulerStrip").picked(60); },
        () => { if (page.chosen !== 60) bad.push("ruler pick " + page.chosen); page.fake = root.onState; },
        () => {
            if (find(page, "awakeBig").text !== "0:44:12") bad.push("countdown " + find(page, "awakeBig").text);
            if (!find(page, "awakeStop")) bad.push("no Stop when on");
            if (page.minutes !== 45) bad.push("ruler while on " + page.minutes);
        },
        () => snap("awake-ruler-on"),
        () => { var f = Object.assign({}, root.onState); page.fake = f; page.pick(90); if (f.started !== 90) bad.push("a new time did not restart it " + f.started); },
        () => { page.fake = root.onState; page.lookOverride = "dial"; },
        () => { if (find(page, "awakeDialTime").text !== "44:12") bad.push("dial " + find(page, "awakeDialTime").text); snap("awake-dial"); },
        () => { page.lookOverride = "cup"; },
        () => {},
        () => {
            var coffee = find(page, "awakeCoffee");
            if (!coffee || Math.abs(coffee.height / coffee.full - 2652000 / 3600000) > 0.02) bad.push("cup fill " + (coffee ? coffee.height / coffee.full : "none"));
            if (find(page, "awakeCupLeft").text !== "45 min left") bad.push("cup words " + find(page, "awakeCupLeft").text);
            if (find(page, "awakeToday").text !== "2 h 15 min") bad.push("today " + find(page, "awakeToday").text);
        },
        () => snap("awake-cup"),
        () => { page.fake = ({ on: true, indefinite: true, remainingMs: 0, totalMs: 0, todayMs: 0, sessions: 1 }); },
        () => { if (find(page, "awakeCupLeft").text !== "Always on") bad.push("always " + find(page, "awakeCupLeft").text); page.lookOverride = ""; },
        // the real switch's today counter (on the stand-in idle switch)
        () => { KeepAwake.start(5); },
        () => { if (!KeepAwake.enabled || KeepAwake.todaySessions < 1 || Math.abs(KeepAwake.total - 300000) > 1) bad.push("start: on " + KeepAwake.enabled + " turns " + KeepAwake.todaySessions + " total " + KeepAwake.total); },
        () => { KeepAwake.stop(); },
        () => { if (KeepAwake.enabled || KeepAwake.total !== 0 || !(KeepAwake.todayMs > 0)) bad.push("stop: on " + KeepAwake.enabled + " today " + KeepAwake.todayMs); }
    ]
    Timer {
        interval: 450; running: true; repeat: true
        onTriggered: {
            var s = step++;
            if (s < steps.length) { steps[s](); return; }
            console.log("RESULT NOTCHAWAKE " + (bad.length ? bad.join("; ") : "ok"));
            Qt.quit();
        }
    }
}
QML
log="$(cd "$tmp" && XDG_STATE_HOME="$tmp/state" QT_QPA_PLATFORM=offscreen timeout 60 quickshell -p "$tmp/shell.qml" 2>&1 | sed -E 's/\x1b\[[0-9;]*m//g')"
errors="$(printf '%s\n' "$log" | grep -E 'notchawake/|KeepAwake' | grep -E 'is not a type|ReferenceError|TypeError|is not defined|unavailable|Unable to assign|Cannot assign|Cannot read' || true)"
fail=0
if [ -n "$errors" ]; then printf 'errors:\n%s\n' "$errors"; fail=1; fi
if ! printf '%s\n' "$log" | grep -q 'RESULT NOTCHAWAKE ok'; then
    printf '%s\n' "$log" | grep 'RESULT NOTCHAWAKE' || printf '%s\n' "$log" | tail -25
    fail=1
fi
grep -q '"sessions"' "$tmp/state/yemi-shell/awake-today.json" 2>/dev/null || { echo "today's count was not saved"; fail=1; }
d="$qs_root/qi/rosa/overlays/IslandDashboard.qml"
grep -qF 'YEMI-Shell: Stay awake page' "$d" && [ "$(grep -c 'panel.page===12' "$d")" -ge 3 ] \
  || { echo "rosa is not patched for the Stay awake page (run qi/tools/qi-yemi.py)"; fail=1; }
# every Stay awake card opens this page: the strip's card (its switch still toggles), Extensions, Live activities
grep -qF 'Pointer {} Tap { onTapped: strip.pageRequested(12) }' "$qs_root/qi/yemi/notchwidgets/WidgetStrip.qml" \
  && grep -qF 'objectName: "widgetAwakeToggle"' "$qs_root/qi/yemi/notchwidgets/WidgetStrip.qml" \
  && grep -qF 'kind: "page",   page: 12' "$qs_root/qi/yemi/extensions/extensions.js" \
  && grep -qF 'case "awake:open"' "$qs_root/qi/yemi/notchlive/NotchLive.qml" \
  || { echo "a Stay awake card does not open the Stay awake page"; fail=1; }
[ "$fail" = 0 ] && echo "PASS notchawake" || { echo "FAIL notchawake"; exit 1; }
