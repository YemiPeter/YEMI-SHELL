#!/usr/bin/env bash
# Volume and brightness on the closed island, moved by the bot (owner, 2026-12-29; qi/yemi/notchlevel), in the real island window, notch and
# capsule, in a real Wayland of its own. No real level is touched: only the message "it changed" is sent.
#  - the straw, or the toss when power is saved: up and down, brightness, sound, microphone; every frame: the outline stands, one bot, which
#    starts and ends where the island's own stands; at the end the strip and the number are what they should be, whole and beside each other;
#  - keys held; full, nothing, above 100 %, muted; from volume to brightness; again while it goes;
#  - the battery, a message, the workspace or the dashboard over it; over the clock; without the bot; while the island is hidden; no movement;
#  - the toss draws nothing between two presses.
# SHOT=<dir> saves pictures; ONLY=notch runs one of the two, PART=straw, toss, levels or rules one part. Without KWin the test is skipped.
#   bash quickshell/tests/qml/notchlevel.sh        exit 0 = pass
set -u
command -v kwin_wayland dbus-run-session >/dev/null || { echo "SKIP notchlevel (no kwin_wayland)"; exit 0; }
here="$(cd "$(dirname "$0")" && pwd)"; qs_root="$(cd "$here/../.." && pwd)"
tmp="$(mktemp -d)"; plugin="${XDG_DATA_HOME:-$HOME/.local/share}/yemi-shell/lib/qt-6/qml"
trap 'rm -rf "${tmp:?}"' EXIT
. "$(dirname "$0")/throwaway-home.inc"
mkdir -p "$tmp/q"
for d in "$qs_root"/*/; do d="$(basename "$d")"; case "$d" in tests|attic) ;; *) cp -a "$qs_root/$d" "$tmp/q/$d" ;; esac; done
echo 'echo "||"' > "$tmp/q/scripts/heat-sensors.sh"      # not this computer's own heat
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
        property var bad: []; property int step: 0; property var steps: []; property real since: 0; property var film: []; property string ways: ""
        function find(i, n) { if (!i || !i.visible) return null; if (i.objectName === n) return i; for (const c of i.children || []) { const x = find(c, n); if (x) return x } return null }
        function snap(n) { const d = Quickshell.env("SHOT"); if (d) (shot.sourceItem = stage, shot).grabToImage(r => r.saveToFile(d + "/" + n + ".png")) }
        function shoot() { const a = surface.mapToItem(null, 0, 0), b = find(gauge, "levelBot"); film.push({ x: a.x, y: a.y, w: surface.width, h: surface.height, r: surface.corner, up: gauge.up, bot: b && gauge.keep === 1 && gauge.opacity > 0.99 ? b.mapToItem(surface, b.width / 2, b.height / 2).x : -1,
            two: gauge.up && gauge.keep === 1 && gauge.bot && pill.visible && pill.opacity > 0.01, v: gauge.shown }) }
        function rests() { const b = find(pill, "botFace"); return b ? b.mapToItem(surface, b.width / 2, b.height / 2).x : -1 }
        function rest(why) { if (gauge.up || gauge.pending) bad.push(why + ": still there"); if (!pill.visible || pill.opacity < 0.9) bad.push(why + ": nothing on the island") }
        function outline(why) { const z = win.closedSize; if (film.length < 20) bad.push(why + ": only " + film.length + " frames"); for (const f of film) if (Math.abs(f.w - z.w) > 0.6 || Math.abs(f.h - z.h) > 0.6 || Math.abs(f.r - z.r) > 0.6 || Math.abs(f.x - film[0].x) > 0.6 || Math.abs(f.y - film[0].y) > 0.1) { bad.push(why + ": the outline moved: " + JSON.stringify(f)); break }
            if (film.some(f => f.two)) bad.push(why + ": two bots") }
        function says(why, want, value) { const n = find(gauge, "levelNumber"), s = find(gauge, "levelStrip"), b = find(gauge, "levelBot"); if (!n || !s) return bad.push(why + ": nothing is drawn"); if (n.text !== want) bad.push(why + ": " + n.text); if (gauge.shown !== value) bad.push(why + ": the strip is at " + gauge.shown)
            const A = n.parent.mapToItem(surface, 0, 0), Z = n.mapToItem(surface, n.width, n.height), p = s.mapToItem(surface, 0, 0), q = s.mapToItem(surface, s.width, 9), e = b ? b.mapToItem(surface, b.width / 2, 0).x - 15 : surface.width - 8
            if (A.x < 8 || p.x - Z.x < 2 || q.x > e + 0.5 || q.x - p.x < 60 || n.opacity * n.parent.opacity * s.opacity * gauge.opacity < 0.99) bad.push(why + ": not in its place: " + [A.x, Z.x, p.x, q.x, e].map(Math.round))
            const f = find(gauge, "levelFluid"); if (!!f !== (value > 0.004)) bad.push(why + ": the fluid " + !!f)
            if (pill.visible && pill.opacity > 0.01) bad.push(why + ": the closed island under it") }
        function add(n, go, until, check) { steps.push([n, go, until, check || (() => {})]) }
        function level(ch, v, flat) { Feedback.flash("x", v, true, "", flat === true, ch) }
        function settled() { return gauge.up && gauge.leave < 0 && gauge.a > 0.3 && (gauge.since > 0.65 || !gauge.moving) && gauge.shown === gauge.value } function gone() { return !gauge.up && since > 300 && pill.opacity > 0.95 }
        function moves(style) { let x = -1; const T = style === "toss"; const mood = why => { const b = find(gauge, "levelBot"), want = T ? (gauge.dir > 0 ? "excited" : "whistle") : gauge.dir > 0 ? "whistle" : "pout"; if (!b || b.mood !== want) bad.push(why + ": the bot looks " + (b && b.mood)); if (!!find(gauge, "levelStraw") === T) bad.push(why + ": the straw"); if (!!find(gauge, "levelDrop") !== T) bad.push(why + ": the drop") }
            for (const [n, ch, from, to] of [["sound up", "sink", 0.4, 0.45], ["sound down", "sink", 0.45, 0.4], ["brightness up", "light", 0.55, 0.65], ["brightness down", "light", 0.65, 0.55], ["microphone up", "source", 0.4, 0.5]]) { const why = style + " " + n
                add(why, () => { x = rests(); film = []; gauge.known = { volume: from, light: from, mic: from }; level(ch, to) }, () => gauge.since > 0.1, () => { if (gauge.style !== style || !gauge.bot) bad.push(why + ": " + gauge.style + " " + gauge.bot); mood(why); snap(why) })
                add(why + " done", () => {}, settled, () => { says(why, String(Math.round(to * 100)), to); snap(why + " done"); win.hub.dismiss() })
                add(why + " goes", () => {}, () => gauge.leave > 0.1, () => snap(why + " goes"))
                add(why + " over", () => {}, gone, () => { rest(why); outline(why); if (gauge.children.some(c => c.item)) bad.push(why + ": something is left"); const b = film.filter(f => f.bot >= 0).map(f => f.bot); if (b.length < 40 || Math.abs(b[0] - x) > 0.7 || Math.abs(b[b.length - 1] - x) > 0.7) bad.push(why + ": the bot does not come from where it stood: " + [x, b[0], b[b.length - 1], b.length])
                    const v = film.filter(f => f.up).map(f => f.v); if (v.some((n, i) => i && (to > from ? n < v[i - 1] : n > v[i - 1]))) bad.push(why + ": the strip goes back and forth"); if (new Set(v).size < 6) bad.push(why + ": the strip jumps"); if (v[0] !== from) bad.push(why + ": it begins at " + v[0]) }) } }
        property real key: 0
        function plan() {
            add("at rest", () => { if (Quickshell.env("PART") !== "rules") gauge.easy = Qt.binding(() => probe.saving) }, () => since > 700, () => { rest("at rest"); snap("rest") })
            const part = Quickshell.env("PART"); if (part === "straw" || part === "toss") { saving = part === "toss"; moves(part); return }
            if (part === "levels") {
            for (const s of ["straw", "toss"]) {
                add(s + " held", () => { saving = s === "toss"; film = []; key = 0.2; gauge.known = { volume: 0.2 }; held.start() }, () => !held.running, () => { if (gauge.drops.length > 6) bad.push("drops pile up") })
                add(s + " held done", () => {}, settled, () => { says(s + " held", "70", 0.7); film = film.filter(f => f.up); level("sink", 0.7, true) })
                add(s + " muted", () => {}, settled, () => { says(s + " muted", "Off", 0.7); if (find(gauge, "levelBot").mood !== "sleepy") bad.push("muted: awake"); snap(s + " muted") })
                add(s + " to full", () => {}, () => since > 60, () => level("sink", 1))
                add(s + " full", () => {}, settled, () => { says(s + " full", "100", 1); snap(s + " full") })
                add(s + " to more", () => {}, () => since > 60, () => level("sink", 1.2))
                add(s + " above 100", () => {}, settled, () => { says(s + " above", "120", 1.2); snap(s + " above") })
                add(s + " to nothing", () => {}, () => since > 60, () => level("sink", 0))
                add(s + " nothing", () => {}, settled, () => { says(s + " nothing", "0", 0); snap(s + " nothing") })
                add(s + " to the brightness", () => {}, () => since > 60, () => { gauge.known.light = 0.3; level("light", 0.35) })
                add(s + " then the brightness", () => {}, () => gauge.since > 0.05, () => { if (gauge.kind !== "light" || Math.abs(gauge.shown - 0.32) > 0.04) bad.push("the brightness begins at " + gauge.shown) })
                add(s + " brightness done", () => {}, settled, () => says(s + " then the brightness", "35", 0.35))
                add(s + " going", () => {}, () => gauge.leave > 0.12, () => { const h = gauge.here; level("light", 0.4); if (Math.abs(gauge.here - h) > 0.01) bad.push("it blinks when it comes back: " + h + " " + gauge.here) })
                add(s + " back again", () => {}, settled, () => { says(s + " back again", "40", 0.4); win.hub.dismiss() })
                add(s + " over", () => {}, gone, () => { rest(s); outline(s) })
            }
            add("the toss stands still", () => level("sink", 0.5), settled, () => { if (gauge.moving) bad.push("the toss moves between two presses"); saving = false; if (gauge.style !== "toss") bad.push("it changes under your eyes"); key = gauge.t })
            add("nothing runs", () => {}, () => since > 250, () => { if (gauge.leave < 0 && gauge.t !== key) bad.push("the toss runs on between two presses") })
            add("the toss goes", () => {}, gone, () => rest("the toss"))
            return }
            add("a message", () => level("sink", 0.55), () => gauge.a > 0.3, () => win.hub.flash("keys", "", "US", -1, true))
            add("takes the island", () => {}, () => since > 400, () => { if (gauge.up || pill.opacity < 0.5) bad.push("it stays over a message"); level("sink", 0.6) })
            add("and it the message", () => {}, settled, () => says("over a message", "60", 0.6))
            add("the message goes", () => {}, gone, () => rest("after the message"))
            add("5 %", () => { QsSvc.PowerAlerts.fake(4, 0) }, () => flip.t > 1.5 && since > 1500, () => level("sink", 0.5))
            add("over the battery", () => {}, () => !flip.up && settled(), () => { says("over the battery", "50", 0.5); snap("battery") })
            add("the battery is back", () => {}, () => flip.t > 1, () => { if (gauge.up) bad.push("it stays over the battery"); QsSvc.PowerAlerts.fake(64, 1); win.hub.dismiss(); flip.end() })
            add("a workspace", () => { flip.end(); win.hub.dismiss() }, () => since > 900 && !flip.up, () => { win.hub.deskTurned("1", "2", 1) })
            add("the volume over it", () => {}, () => desk.a > 0.3, () => level("sink", 0.45))
            add("the volume has it", () => {}, settled, () => { if (desk.up) bad.push("the workspace stays"); says("over the workspace", "45", 0.45) })
            add("the workspace over the volume", () => {}, () => gauge.leave >= 0, () => win.hub.deskTurned("2", "3", 1))
            add("the workspace has it", () => {}, () => since > 290, () => { if (gauge.up || !desk.up) bad.push("the volume stays over the workspace") })
            add("both over", () => {}, () => !desk.up && gone(), () => rest("after the workspace"))
            add("the dashboard", () => level("sink", 0.4), () => gauge.a > 0.3, () => { win.dashboardRequested = true })
            add("the dashboard comes", () => {}, () => win.dashboardCover && since > 900, () => { if (gauge.up) bad.push("it stays under the dashboard"); if (win.hub.flashKind === "osd") bad.push("a level on its way out stays behind the dashboard")
                const V = QsSvc.VolumeOrigin, was = V.sidePulse; level("sink", 0.35); if (gauge.up || gauge.pending || win.wide || win.hub.flashKind === "osd") bad.push("a level under the dashboard: " + win.hub.flashKind); if (V.sidePulse !== was + 1 || V.sideValue !== 0.35) bad.push("the bar at the edge does not show it")
                win.hub.dismiss(); win.dashboardRequested = false })
            add("the dashboard goes", () => {}, () => gone() && since > 1200, () => { rest("after the dashboard"); QsSingletons.Flags.islandTime = true })
            add("the clock", () => {}, () => since > 900 && !pill.faceUp, () => { film = []; level("sink", 0.4) })
            add("over the clock", () => {}, settled, () => { if (gauge.bot) bad.push("a bot, where a clock was"); says("over the clock", "40", 0.4); snap("clock") })
            add("the clock is back", () => {}, gone, () => { rest("the clock"); outline("over the clock"); QsSingletons.Flags.islandTime = false })
            add("without the bot", () => { QsSingletons.Flags.islandBot = false }, () => since > 500, () => { film = []; level("sink", 0.45) })
            add("only the strip", () => {}, settled, () => { says("without the bot", "45", 0.45); if (find(gauge, "levelBot") || find(gauge, "levelStraw")) bad.push("a bot, switched off"); snap("nobot") })
            add("only the strip goes", () => {}, () => !gauge.up, () => { outline("without the bot"); QsSingletons.Flags.islandBot = true })
            add("hidden", () => { IslandBus.locked = true }, () => since > 900, () => { level("sink", 0.5); if (gauge.up || !gauge.pending) bad.push("hidden: " + gauge.up) })
            add("it comes out", () => { IslandBus.locked = false; level("sink", 0.55) }, settled, () => says("it comes out", "55", 0.55))
            add("out and over", () => {}, gone, () => rest("after hiding"))
            add("no movement", () => { NativeSettings.SettingsPreferences.accessibility.reduceMotion = true }, () => since > 700, () => { film = []; level("sink", 0.8) })
            add("there at once", () => {}, () => since > 60, () => { says("at once", "80", 0.8); if (!gauge.still || gauge.moving) bad.push("no movement: it moves"); snap("still") })
            add("gone at once", () => {}, () => !gauge.up, () => { if (since < 1200) bad.push("gone too soon: " + since); outline("no movement") })
            const rs = NativeSettings.RenderingState, easy = (why, want) => { if (gauge.easy !== want) bad.push(why + ": easy " + gauge.easy) }
            add("which one", () => {}, () => since > 60, () => { easy("as it comes", false); rs.set("motionScale", 0.6); easy("shorter animations", true); rs.set("motionScale", 1); easy("back", false)
                rs.set("ambientAnimations", false); easy("no looping effects", true); rs.set("ambientAnimations", true); QsSvc.PowerAlerts.fake(18, 0); easy("a low battery", true); QsSvc.PowerAlerts.fake(18, 1); easy("a low battery, charging", false) })
        }
        property bool saving: false
        Component.onCompleted: { QsSvc.PowerAlerts.fake(64, 1); begin.start() }      // never this computer's own battery
    }
    ShaderEffectSource { id: shot; x: 0; y: 300; width: stage.width + 40; height: stage.height + 8; sourceRect: Qt.rect(-20, 0, width, height); live: true; visible: !!Quickshell.env("SHOT") }
    FrameAnimation { running: true; onTriggered: probe.shoot() }
    Timer { id: held; interval: 33; repeat: true; onTriggered: { probe.key = Math.min(0.7, probe.key + 0.02); probe.level("sink", probe.key); if (probe.key >= 0.7) stop() } }
    Timer { id: begin; interval: 3600; onTriggered: { const f = QsSingletons.Flags; f.islandTime = false; probe.plan(); next.go() } }
    Timer { id: next; interval: 16; repeat: true
        property real from: 0
        function go() { console.log("AT " + probe.steps[probe.step][0]); from = Date.now(); probe.since = 0; try { probe.steps[probe.step][1]() } catch (e) { probe.bad.push(probe.steps[probe.step][0] + ": " + e) } start() }
        onTriggered: { const s = probe.steps[probe.step]; probe.since = Date.now() - from; const late = probe.since > 7000; if (!late && !s[2]()) return; stop()
            if (late) probe.bad.push(s[0] + ": did not come (a " + gauge.a + ", since " + gauge.since + ", " + win.hub.kind + ")"); else try { s[3]() } catch (e) { probe.bad.push(s[0] + ": " + e) }
            if (++probe.step < probe.steps.length && probe.bad.length < 12) return go(); console.log("RESULT " + (probe.bad.length ? "bad " + probe.bad.join(" ;; ") : "ok") + " | " + probe.ways + Math.round(win.closedSize.w) + "x" + Math.round(win.closedSize.h)); Qt.quit() } }
''' + mark))
P
one() { # NAME SHAPE MIDDLE PART
    local t="$tmp/$1-$4"; mkdir -p "$t/home/.config/yemi-shell/rosa" "$t/home/.cache" "$t/state/quickshell"; mkdir -m 700 "$t/run"; cp -a "$tmp/q" "$t/q"
    echo '{"barStyle":"mac","schemaVersion":1}' > "$t/state/quickshell/flags.json"; echo "{\"style\":{\"surfaceMode\":\"$2\"}}" > "$t/home/.config/yemi-shell/rosa/island.json"
    echo "PART=$4 QT_QPA_PLATFORM=wayland timeout 60 quickshell -p '$t/q/shell.qml' > '$t/log' 2>&1" > "$t/go.sh"
    env -u WAYLAND_DISPLAY -u DISPLAY -u HYPRLAND_INSTANCE_SIGNATURE -u NIRI_SOCKET HOME="$t/home" XDG_CONFIG_HOME="$t/home/.config" XDG_CACHE_HOME="$t/home/.cache" XDG_STATE_HOME="$t/state" \
        XDG_RUNTIME_DIR="$t/run" QML_IMPORT_PATH="$plugin" SHOT="${SHOT:+$SHOT/$1}" timeout 70 setpriv --no-new-privs dbus-run-session -- kwin_wayland --virtual --width 1920 --height 1080 --no-lockscreen --no-global-shortcuts \
        --exit-with-session "bash $t/go.sh" > "$t/kwin" 2>&1
    local log; log="$(sed -E 's/\x1b\[[0-9;]*m//g' "$t/log" 2>/dev/null)"
    grep -E "IslandWindow|IslandPill|notchlevel|notchbot" <<<"$log" | grep -E "is not a type|ReferenceError|TypeError|Unable to assign|Binding loop|Cannot" | sort -u | head -5 | cut -c1-300 | grep . && { echo "FAIL $1 $4"; grep RESULT <<<"$log" | cut -c1-1500; return 1; }
    grep -qF "RESULT ok | " <<<"$log" && { echo "ok $1 $4"; return 0; }
    echo "FAIL $1 $4"; grep "AT " <<<"$log" | tail -1; grep -E "RESULT|caused by|is not a type|ERROR" <<<"$log" | tail -6 | cut -c1-2500; tail -4 <<<"$log" | cut -c1-300; tail -3 "$t/kwin" | cut -c1-300; return 1
}
[ -n "${SHOT:-}" ] && mkdir -p "$SHOT/notch" "$SHOT/capsule"
fail=0
for shape in ${ONLY:-notch capsule}; do
    jobs=
    for part in ${PART:-straw toss levels rules}; do one $shape $([ $shape = notch ] && echo notch 440x97 || echo island 344x78) $part & jobs="$jobs $!"; done
    for p in $jobs; do wait "$p" || fail=1; done
done
[ "$fail" = 0 ] && echo "notchlevel: ok" || echo "notchlevel: FAILED"
exit "$fail"
