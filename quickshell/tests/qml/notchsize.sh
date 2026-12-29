#!/usr/bin/env bash
# The exact size of the closed island (owner, 2026-12-29; docs/ISLAND-PILL.md): the real island window (Island.qml, IslandWindow.qml),
# in a throwaway home, on an invisible screen of its own (KWin's virtual one). Three at the same time: the notch and the capsule on a
# 1920 x 1080 screen, and the notch on a smaller one with the island used alone (no bar: its waiting symbol too). Everything that goes on is pretend.
#  - every look the closed island has: the same width, height and corner, and what is in it stays inside;
#  - sizes saved from before (pillHeight, pillMin, radius) change nothing;
#  - no bell but for a notification: an app that opens shows its own icon in the circle, and no message leaves as a bell;
#  - it stands still: on every frame of a workspace change, a hover, a press, a failed command, a new event the outline is where it was; a pop-up
#    and the dashboard grow and shrink straight to their size, never past it and never below the closed one (bounces: off, 2026-12-29);
#  - a pop-up may be larger, never smaller, and the exact size is back after it.
# SHOT=<dir> saves pictures; ONLY="notch" runs one of the three (notch, capsule, small). Without KWin the test is skipped.
#   bash quickshell/tests/qml/notchsize.sh        exit 0 = pass
set -u
command -v kwin_wayland dbus-run-session >/dev/null || { echo "SKIP notchsize (no kwin_wayland)"; exit 0; }
here="$(cd "$(dirname "$0")" && pwd)"; qs_root="$(cd "$here/../.." && pwd)"
tmp="$(mktemp -d)"; plugin="${XDG_DATA_HOME:-$HOME/.local/share}/yemi-shell/lib/qt-6/qml"
trap 'rm -rf "${tmp:?}"' EXIT
. "$(dirname "$0")/throwaway-home.inc"
mkdir -p "$tmp/q"
for d in "$qs_root"/*/; do d="$(basename "$d")"; case "$d" in tests|attic) ;; *) cp -a "$qs_root/$d" "$tmp/q/$d" ;; esac; done
echo 'echo "||"' > "$tmp/q/scripts/heat-sensors.sh"      # not this computer's own heat: it can run hot under many tests
{ grep -E '^import qs\.qi\..* as QiModule' "$qs_root/shell.qml"; cat <<'QML'
import QtQuick
import Quickshell
import qs.qi.rosa.overlays as Rosa
ShellRoot { Rosa.Island {} }
QML
} > "$tmp/q/shell.qml"
python3 -I - "$tmp/q/qi/rosa/overlays/IslandWindow.qml" <<'P'
import sys
p = sys.argv[1]; s = open(p).read(); mark = '    MorphSpring {\n        id: morph\n'; assert s.count(mark) == 1
open(p, 'w').write(s.replace(mark, '''    // the test, inside the window so that it can see everything
    QtObject { id: probe
        property var bad: []; property int step: 0; property var steps: []; property int looked: 0
        readonly property var f: QsSingletons.Flags
        function find(i, n) { if (!i) return null; if (i.objectName === n) return i; for (const c of i.children || []) { const x = find(c, n); if (x) return x } return null }
        function exact(why) { const z = win.closedSize; probe.looked++
            if (Math.abs(surface.width - z.w) > 1 || Math.abs(surface.height - z.h) > 1) bad.push(why + ": " + surface.width + " x " + surface.height)
            if (Math.abs(surface.corner - z.r) > 0.6) bad.push(why + ": corner " + surface.corner) }
        function holds(face, why) { exact(why); const i = find(pill, face); if (!i || !i.visible || i.opacity < 0.5) return bad.push(why + ": no " + face)
            const m = i.mapToItem(surface, 0, 0), e = i.mapToItem(surface, i.width, i.height)
            if (m.x < win.closedSize.pad - 1 || e.x > surface.width - win.closedSize.pad + 1) bad.push(why + ": from " + Math.round(m.x) + " to " + Math.round(e.x) + " of " + surface.width) }
        function snap(n) { const d = Quickshell.env("SHOT"); if (d) (shot.sourceItem = stage, shot).grabToImage(r => r.saveToFile(d + "/" + n + ".png")) }
        // every frame: the outline as it is on the screen
        property var film: []
        // no bell where there is no notification (owner, 2026-12-29): looked for on every frame while `quiet`
        property bool quiet: false
        function bells(i, seen) { if (!i || !i.visible || seen * i.opacity < 0.03) return ""; if (i.visible && i.icon !== undefined && /bell|notch\/circle/.test(String(i.icon))) return String(i.icon); for (const c of i.children || []) { const x = bells(c, seen * i.opacity); if (x) return x } return "" }
        function ring() { const b = quiet && bells(stage, 1); if (b && !bad.some(x => x.startsWith("a bell"))) bad.push("a bell at " + steps[step][0]) }
        function shoot() { const a = surface.mapToItem(null, 0, 0), b = surface.mapToItem(null, surface.width, surface.height), d = yemiDashboardLoader.item; film.push({ l: a.x, r: b.x, t: a.y, b: b.y, dash: d && d.visible ? d.yemiBody.width : 0, dashH: d && d.visible ? d.yemiBody.height : 0 }) }
        function span(k) { const v = film.map(x => k === "w" ? x.r - x.l : k === "c" ? (x.r + x.l) / 2 : x[k]); return Math.max(...v) - Math.min(...v) }
        function still(why, keys) { if (film.length < 8) bad.push(why + ": only " + film.length + " frames seen"); for (const k of keys) if (span(k) > 0.6) bad.push(why + ": " + k + " moves by " + Math.round(span(k) * 10) / 10) }
        function past(why, get) { const v = film.map(get).filter(x => x > 0), a = v[0], b = v[v.length - 1], lo = Math.min(a, b), hi = Math.max(a, b); if (Math.max(...v) > hi + 1 || Math.min(...v) < lo - 1) bad.push(why + ": from " + Math.round(a) + " to " + Math.round(b) + " it went to " + Math.round(Math.min(...v)) + " and " + Math.round(Math.max(...v))) }
        // [what, wait, start, check]
        function look(name, flag, looks, face, start, stop) { for (const l of looks) steps.push([name + " " + l, () => { f[flag] = l; start() }, () => { holds(face, name + " " + l); snap(name + "-" + l) }]); steps.push([name + " over", stop, () => exact("after " + name)]) }
        function plan() {
            steps.push(["the face", () => { f.islandTime = false }, () => { exact("the face"); snap("face"); if (win.attachedNotch !== (Quickshell.env("SHAPE") === "notch")) bad.push("the wrong shape")
                const t = find(surface, "notchTop"); if (!t || t.visible !== win.attachedNotch) bad.push("the curve at the top")
                if (t && t.visible) { const a = t.mapToItem(null, 0, 0).x, b = t.mapToItem(null, t.width, 0).x; if (a < 0 || b > win.width || Math.abs(b - a - surface.width - 2 * win.closedSize.top) > 1) bad.push("the curve is cut off: " + a + " to " + b + " of " + win.width) } }])
            // the notch and the capsule: the bot at the right end, nothing else (qi/yemi/notchbot)
            if (f.barStyle === "mac") steps.push(["the bot", () => {}, () => { const b = find(pill, "botFace"), pad = win.closedSize.pad
                snap("bot"); if (!b || !b.visible || find(pill, "islandFace").opacity < 0.9) { bad.push("no bot"); return }
                if (b.height > win.closedSize.h / 2 || b.width > 0.7 * win.closedSize.h) bad.push("the bot is too large: " + b.width + " x " + b.height)
                const right = surface.width - b.mapToItem(surface, b.width, 0).x
                if (right < pad || right > 2.5 * pad) bad.push("the bot ends " + Math.round(right) + " from the right end") }])
            steps.push(["no look", () => { f.islandRestClock = "off" }, () => exact("nothing on it")])
            look("clock", "islandRestClock", NotchRestJs.LOOKS, "restFace", () => { f.islandTime = true }, () => {})
            look("dnd", "islandRestDnd", NotchRestJs.DNDS, "dndFace", () => Dnd.preview(12), () => Dnd.preview(-1))
            look("awake", "islandRestAwake", NotchRestJs.AWAKES, "awakeFace", () => NativeSettings.KeepAwake.preview(42), () => NativeSettings.KeepAwake.preview(-1))
            look("progress", "islandRestProgress", NotchRestJs.PROGRESSES, "progressFace", () => NativeSettings.Progress.preview(64), () => NativeSettings.Progress.preview(-2))
            if (f.barStyle !== "mac") look("waiting", "islandRestWaiting", NotchRestJs.WAITINGS, "waitingFace", () => NativeSettings.Waiting.preview(5), () => NativeSettings.Waiting.preview(-1))
            look("hot", "islandRestHot", NotchRestJs.HOTS, "heatFace", () => QsSvc.Heat.preview(91), () => QsSvc.Heat.preview(0))
            steps.push(["a call comes", () => NativeSettings.MicCam.preview("both"), () => {}])
            look("call", "islandRestMicCam", NotchRestJs.MICCAMS, "micCamFace", () => NativeSettings.MicCam.preview("both"), () => NativeSettings.MicCam.preview(""))
            look("timer", "islandRestTimer", NotchRestJs.TIMERS, "timerFace", () => { Timers.localItems = [{ id: "t1", label: "Tea", total: 7200, endsAt: Date.now() + 5000000, left: 5000, running: true, ringing: false, muted: true }]; }, () => { Timers.localItems = [] })
            steps.push(["too wide", () => { pill.fixedSize = { w: 90, h: 36, r: 18, top: 0, pad: 10 }; Timers.localItems = [{ id: "t1", label: "Tea", total: 7200, endsAt: Date.now() + 5000000, left: 5000, running: true, ringing: false, muted: true }] },
                () => { const i = find(pill, "timerFace"), a = i.mapToItem(surface, 0, 0).x, b = i.mapToItem(surface, i.width, 0).x; if (b - a > 71 || b - a < 60 || Math.abs((a + b) / 2 - surface.width / 2) > 2) bad.push("too wide, not made smaller: " + a + " to " + b); pill.fixedSize = Qt.binding(() => win.closedSize); Timers.localItems = [] }])
            const outline = ["l", "r", "t", "b"];
            for (const [n, go] of [["hover", () => { win.hovering = true }], ["hover over", () => { win.hovering = false }], ["press", () => { win.pressed = true }], ["press over", () => { win.pressed = false }],
                ["a workspace beside", () => win.hub.deskMoved(1)], ["a failed command", () => win.hub.shook()], ["a bump", () => win.bump()]])
                steps.push([n, () => { film = []; go() }, () => still(n, outline)])
            steps.push(["workspace", () => { film = []; win.hub.deskDir = 1; win.hub.deskMoved(1); win.hub.flash("desk", "", "2", -1, true) }, () => { still("workspace", win.attachedNotch ? outline : ["t", "b", "c"]); past("workspace", x => x.r - x.l); snap("pop-workspace"); const pr = find(pill, "activity-compact"); if (Math.abs(pr.preferredCompactWidth - pr.rowWide - 28) > 1) bad.push("workspace numbers need " + pr.rowWide + ", told " + pr.preferredCompactWidth) }])
            steps.push(["workspace over", () => { film = []; win.hub.dismiss() }, () => { still("workspace over", win.attachedNotch ? outline : ["t", "b", "c"]); past("workspace over", x => x.r - x.l); exact("after a workspace") }])
            steps.push(["the dashboard", () => { film = []; win.dashboardRequested = true }, () => {}])
            steps.push(["it is open", () => {}, () => { past("the dashboard opens", x => x.dash); past("the dashboard opens, height", x => x.dashH); if (film[film.length - 1].dash < 600) bad.push("no dashboard") }])
            steps.push(["the dashboard shuts", () => { film = []; win.dashboardRequested = false }, () => {}])
            steps.push(["it is shut", () => {}, () => { past("the dashboard shuts", x => x.dash); past("the dashboard shuts, height", x => x.dashH); still("the dashboard shuts", outline); exact("after the dashboard") }])
            const app = { id: "files", name: "Files", icon: "system-file-manager", startupClass: "x", running: false }
            const circle = why => { const i = find(stage, "slotApp"); if (!i || !i.visible || String(i.source).indexOf("system-file-manager") < 0) bad.push(why + ": not the app's own icon"); exact(why) }
            steps.push(["an app opens", () => { quiet = true; win.hub.launch = app; win.hub.launchPhase = "wait" }, () => { circle("an app opens"); snap("app") }])
            steps.push(["it is there", () => { win.hub.launchPhase = "ok" }, () => circle("it is there")])
            steps.push(["the circle goes", () => { win.hub.launch = null; win.hub.launchPhase = "" }, () => exact("the circle goes")])
            for (const [k, t] of [["desk", "2"], ["keys", "US"], ["clip", "Copied"]]) { steps.push([k + " shows", () => win.hub.flash(k, "x", t, -1, true), () => {}]); steps.push([k + " goes", () => win.hub.dismiss(), () => exact(k + " goes")]) }
            steps.push(["quiet over", () => { quiet = false }, () => {}])
            for (const [n, go] of [["osd", () => win.hub.flash("osd", "", "40%", 0.4, true)], ["words", () => win.hub.flash("cmd", "", "A long line about something that is done", -1, true)]]) {
                steps.push([n, go, () => { if (surface.width < win.closedSize.w - 1 || surface.height < win.closedSize.h - 1) bad.push(n + ": smaller than closed: " + surface.width + " x " + surface.height); snap("pop-" + n) }])
                steps.push([n + " over", () => win.hub.dismiss(), () => exact("after " + n)]) }
        }
        Component.onCompleted: begin.start()
    }
    ShaderEffectSource { id: shot; x: 0; y: 300; width: stage.width + 40; height: stage.height + 8; sourceRect: Qt.rect(-20, 0, width, height); live: true; visible: !!Quickshell.env("SHOT") }
    FrameAnimation { running: true; onTriggered: { probe.shoot(); probe.ring() } }
    Timer { id: begin; interval: 3500; onTriggered: { probe.f.islandRestBattery = false; probe.f.islandRestSmartBattery = false; probe.plan(); go.start() } }
    Timer { id: go; interval: 20; onTriggered: { try { probe.steps[probe.step][1]() } catch (e) { probe.bad.push(probe.steps[probe.step][0] + ": " + e) } done.start() } }
    Timer { id: done; interval: 620; onTriggered: { try { probe.steps[probe.step][2]() } catch (e) { probe.bad.push(probe.steps[probe.step][0] + ": " + e) }
        if (++probe.step < probe.steps.length) return go.start()
        console.log("RESULT " + (probe.bad.length ? "bad " + probe.bad.join(" ;; ") : "ok") + " | " + win.modelData.width + "x" + win.modelData.height + " " + surface.width + "x" + surface.height + " r" + surface.corner + " looked " + probe.looked); Qt.quit() } }
''' + mark))
P
sed -i 's/^    property real capsuleCorner: 18/    property alias yemiBody: body\n&/' "$tmp/q/qi/rosa/overlays/IslandDashboard.qml"
# setpriv: without it KWin runs at real-time priority, and the system kills it (exit 137) when the computer is busy
one() { # NAME SHAPE WIDTH HEIGHT EXPECTED STYLE
    local t="$tmp/$1"; mkdir -p "$t/home/.config/yemi-shell/rosa" "$t/home/.cache" "$t/state/quickshell"; mkdir -m 700 "$t/run"; cp -a "$tmp/q" "$t/q"
    echo '{"barStyle":"'"$6"'","schemaVersion":1}' > "$t/state/quickshell/flags.json"
    # as somebody had it before: none of the three sizes may count any more
    echo "{\"style\":{\"surfaceMode\":\"$2\",\"pillHeight\":60,\"pillMin\":410,\"radius\":3}}" > "$t/home/.config/yemi-shell/rosa/island.json"
    echo "SHAPE=$2 QT_QPA_PLATFORM=wayland timeout 75 quickshell -p '$t/q/shell.qml' > '$t/log' 2>&1" > "$t/go.sh"
    env -u WAYLAND_DISPLAY -u DISPLAY -u HYPRLAND_INSTANCE_SIGNATURE -u NIRI_SOCKET HOME="$t/home" XDG_CONFIG_HOME="$t/home/.config" XDG_CACHE_HOME="$t/home/.cache" XDG_STATE_HOME="$t/state" \
        XDG_RUNTIME_DIR="$t/run" QML_IMPORT_PATH="$plugin" SHOT="${SHOT:+$SHOT/$1}" timeout 90 setpriv --no-new-privs dbus-run-session -- kwin_wayland --virtual --width "$3" --height "$4" --no-lockscreen --no-global-shortcuts \
        --exit-with-session "bash $t/go.sh" > "$t/kwin" 2>&1
    local log; log="$(sed -E 's/\x1b\[[0-9;]*m//g' "$t/log" 2>/dev/null)"
    grep -E "IslandWindow|IslandPill|IslandConfig|notchsize" <<<"$log" | grep -E "is not a type|ReferenceError|TypeError|Unable to assign|Binding loop|Cannot" | sort -u | head -5 | cut -c1-300 | grep . && { echo "FAIL $1"; return 1; }
    grep -qF "RESULT ok | $5" <<<"$log" && { echo "ok $1: $(grep -o 'RESULT ok.*' <<<"$log")"; return 0; }
    echo "FAIL $1 (wanted $5)"; grep -E "RESULT|caused by|is not a type|ERROR" <<<"$log" | tail -6 | cut -c1-2500; tail -4 <<<"$log" | cut -c1-300; tail -3 "$t/kwin" | cut -c1-300; return 1
}
[ -n "${SHOT:-}" ] && mkdir -p "$SHOT/notch" "$SHOT/capsule" "$SHOT/small"
only="${ONLY:-notch capsule small}"; a= b= c=
[[ $only == *notch* ]] && { one notch notch 1920 1080 "1920x1080 356x36 r14" mac & a=$!; }
[[ $only == *capsule* ]] && { one capsule island 1920 1080 "1920x1080 196x36 r18" mac & b=$!; }
[[ $only == *small* ]] && { one small notch 1280 960 "1280x960 316x32 r12" island & c=$!; }
fail=0; for p in $a $b $c; do wait "$p" || fail=1; done
[ "$fail" = 0 ] && echo "notchsize: ok" || echo "notchsize: FAILED"
exit "$fail"
