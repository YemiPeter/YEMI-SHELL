#!/usr/bin/env bash
# Charging and low battery flip in on the closed island (owner, 2026-12-29; docs/ISLAND-PILL.md, the bot's rules; qi/yemi/notchflip): the real
# island window (Island.qml, IslandWindow.qml) in the Mac style, in a throwaway home, on an invisible screen of its own (KWin's virtual one), the
# notch and the capsule at the same time. The battery is a pretend one (PowerAlerts.fake).
#  - each of the four flips: on every frame the outline stays in its place and only grows, to exactly the middle size, and shrinks back; the
#    battery is at the left and the number at the right, all of it inside; the bot is away meanwhile and back at the end; then nothing is left;
#  - the charger going in shows, and going out, as the percentage alone; 50 % too; switched off in Settings they do not; plugged in while it warns: it turns green where it is;
#  - 5 % stays, lets a volume change by and comes back; a press opens Home and hides it;
#  - the dashboard takes the island at once; with something else on the island that is what comes back, not the bot; no movement: there at once.
# SHOT=<dir> saves pictures; ONLY=notch runs one of the two, PART=flips or rules one half. Without KWin the test is skipped.
#   bash quickshell/tests/qml/notchflip.sh        exit 0 = pass
set -u
command -v kwin_wayland dbus-run-session >/dev/null || { echo "SKIP notchflip (no kwin_wayland)"; exit 0; }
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
# one after the other instead of at random (the picking itself: tests/js/notchflip.test.js)
sed -i 's/^function choose(now, rnd) {.*/var _n = 0; function choose(now, rnd) { return WAYS[_n++ % 4]; }/' "$tmp/q/qi/yemi/notchflip/flip.js"; grep -q 'WAYS\[_n++' "$tmp/q/qi/yemi/notchflip/flip.js" || { echo "FAIL: choose() has changed"; exit 1; }
python3 -I - "$tmp/q/qi/rosa/overlays/IslandWindow.qml" <<'P'
import sys
p = sys.argv[1]; s = open(p).read(); mark = '    MorphSpring {\n        id: morph\n'; assert s.count(mark) == 1
open(p, 'w').write(s.replace(mark, '''    // the test, inside the window so that it can see everything
    QtObject { id: probe
        property var bad: []; property int step: 0; property var steps: []; property real since: 0; property var film: []; property string ways: ""
        readonly property var pa: QsSvc.PowerAlerts
        function find(i, n) { if (!i || !i.visible) return null; if (i.objectName === n) return i; for (const c of i.children || []) { const x = find(c, n); if (x) return x } return null }
        function snap(n) { const d = Quickshell.env("SHOT"); if (d) (shot.sourceItem = stage, shot).grabToImage(r => r.saveToFile(d + "/" + n + ".png")) }
        function shoot() { const a = surface.mapToItem(null, 0, 0); film.push({ x: a.x + surface.width / 2, y: a.y, w: surface.width, h: surface.height, t: flip.t, up: flip.up, pill: pill.visible && pill.opacity > 0.01 }) }
        function rest(why) { const z = win.closedSize; if (flip.up) bad.push(why + ": still there"); if (Math.abs(surface.width - z.w) > 1 || Math.abs(surface.height - z.h) > 1 || Math.abs(surface.corner - z.r) > 0.6) bad.push(why + ": " + surface.width + " x " + surface.height + " r" + surface.corner)
            if (!pill.visible || pill.opacity < 0.9) bad.push(why + ": nothing on the island") }
        function says(why, want) { const m = win.middleSize, b = find(flip, "flipBattery"), n = find(flip, "flipNumber"), t = find(flip, "flipTitle"), u = find(flip, "flipSub"); if (!b || !n || !t || !u) return bad.push(why + ": something is missing: " + [b, n, t, u].map(x => !!x))
            const got = [t.text, u.text, n.text].join(" | "); if (got !== want) bad.push(why + ": " + got)
            if (Math.abs(surface.width - m.w) > 1 || Math.abs(surface.height - m.h) > 1 || Math.abs(surface.corner - m.r) > 1) bad.push(why + ": " + surface.width + " x " + surface.height + " r" + surface.corner)
            const box = i => [i.mapToItem(surface, 0, 0), i.mapToItem(surface, i.width, i.height)], B = box(b), N = box(n), T = box(t)
            if (!(B[0].x > 8 && B[0].x < 40 && B[1].x < T[0].x && T[0].x + t.contentWidth < N[0].x && N[1].x < m.w - 8 && N[1].x > m.w - 45)) bad.push(why + ": from left to right " + [B[0].x, B[1].x, T[0].x, T[0].x + t.contentWidth, N[0].x, N[1].x].map(Math.round))
            if (t.truncated || u.truncated) bad.push(why + ": the words are cut off"); for (const i of [B, N, T]) if (i[0].y < 3 || i[1].y > m.h - 3) bad.push(why + ": not inside")
            if (pill.visible && pill.opacity > 0.01) bad.push(why + ": the closed island under it") }
        function outline(why) { const z = win.closedSize, m = win.middleSize, v = film.filter(f => f.up); if (v.length < 20) bad.push(why + ": only " + v.length + " frames")
            for (const k of ["x", "y"]) { const a = film.map(f => f[k]); if (Math.max(...a) - Math.min(...a) > 0.6) bad.push(why + ": moves, " + k) }
            for (const [k, lo, hi] of [["w", z.w, m.w], ["h", z.h, m.h]]) { const a = film.map(f => f[k]); if (Math.min(...a) < lo - 1 || Math.max(...a) > hi + 1) bad.push(why + ": " + k + " from " + Math.min(...a) + " to " + Math.max(...a)); if (Math.max(...a) < hi - 1) bad.push(why + ": never its size, " + k) }
            const peak = v.findIndex(f => f.w > m.w - 1); for (let i = 1; i <= peak; i++) if (v[i].w < v[i - 1].w - 0.1) { bad.push(why + ": shrinks while it grows"); break } }
        // [name, start, when to go on, check]
        function add(n, go, until, check) { steps.push([n, go, until, check || (() => {})]) }
        function held() { return flip.t >= 3 && flip.t < 3.5 && flip.pour === 1 } function gone() { return !flip.up && since > 300 }
        function plan() {
            add("at rest", () => { QsSingletons.Flags.batteryOnUnplug = false; pa.fake(64, 0); QsSingletons.Flags.batteryOnUnplug = true }, () => since > 700, () => { rest("at rest"); snap("rest") })
            if (Quickshell.env("PART") === "flips") for (const w of ["roll", "card", "clock", "drum"]) {
                add(w, () => { film = []; win.hub.dismiss(); pa.real(); pa.fake(18, 0) }, held, () => { ways += flip.way + " "; if (flip.way !== w || !flip.bot) bad.push(w + ": " + flip.way + " " + flip.bot); says(w, "Low Battery | Plug in soon | 18%"); snap(w); win.hub.dismiss() })
                add(w + " leaves", () => {}, () => flip.t > 4.1 && flip.t < 4.55, () => { const z = win.closedSize; if (Math.abs(surface.width - z.w) > 1 || Math.abs(surface.height - z.h) > 1) bad.push(w + " leaves: the small row: " + surface.width + " x " + surface.height); snap(w + "-small") })
                add(w + " over", () => {}, gone, () => { outline(w); rest(w); if (flip.way !== "" || flip.children.some(c => c.item)) bad.push(w + ": something is left") }) }
            if (Quickshell.env("PART") === "flips") return;
            add("out", () => { pa.fake(64, 1); win.hub.dismiss(); flip.end() }, gone, () => {})
            add("the charger goes out", () => pa.fake(64, 0), held, () => { says("the charger goes out", " |  | 64%"); snap("out"); win.hub.dismiss() })      // only the percentage
            add("out over", () => {}, gone, () => rest("out over"))
            add("half", () => pa.fake(50, 0), held, () => { says("half", "Half Battery | 2 h 30 min left | 50%"); if (String(find(flip, "flipNumber").color) !== "#ffc163") bad.push("half is not amber"); snap("half"); win.hub.dismiss() })
            add("half over", () => {}, gone, () => { QsSingletons.Flags.batteryOnUnplug = false; QsSingletons.Flags.batteryOnPlug = false; pa.fake(64, 1); pa.fake(64, 0) })
            add("switched off in Settings", () => {}, () => since > 500, () => { if (flip.up) bad.push("it shows, switched off in Settings"); QsSingletons.Flags.batteryOnUnplug = true; QsSingletons.Flags.batteryOnPlug = true })
            add("the charger", () => pa.fake(64, 1), held, () => { says("the charger", "Charging | Full in 54 min | 64%"); snap("charger") })
            add("it leaves by itself", () => {}, gone, () => rest("the charger over"))
            add("low, then the charger", () => { pa.fake(9, 0) }, held, () => { says("10 %", "Low Battery | Plug in soon | 9%"); pa.fake(9, 1) })
            add("in its place", () => {}, () => flip.pour === 1 && since > 200, () => { says("in its place", "Charging | Full in 2 h 17 min | 9%"); if (flip.t < 3 || flip.t > 3.1) bad.push("it did not stay: " + flip.t); win.hub.dismiss() })
            add("over", () => {}, gone, () => rest("in its place"))
            add("5 %", () => { pa.fake(4, 0); win.hub.dismiss() }, () => held() && since > 1500, () => { says("5 %", "Low Battery | Plug in now | 4%"); win.hub.flash("osd", "", "40%", 0.4, true) })
            add("the volume", () => {}, () => since > 700, () => { const l = find(gauge, "levelStrip"), z = win.closedSize; if (flip.up || win.hub.kind !== "osd" || !l || !gauge.up || gauge.opacity < 0.99 || pill.opacity > 0.01) bad.push("the volume does not show over 5 %: " + [win.hub.kind, flip.up, gauge.up, !!l, gauge.opacity, pill.opacity])
                if (Math.abs(surface.width - z.w) > 1 || Math.abs(surface.height - z.h) > 1) bad.push("the volume over 5 %: " + surface.width + " x " + surface.height); snap("volume"); win.hub.dismiss() })
            add("5 % again", () => {}, held, () => { says("5 % again", "Low Battery | Plug in now | 4%"); win.expandCompactActivity() })
            add("a press", () => {}, () => !flip.up && win.dashboardRequested, () => { if (flip.up || !win.dashboardRequested || !pa.hidden) bad.push("a press: " + [flip.up, win.dashboardRequested, pa.hidden]); win.dashboardRequested = false; pa.fake(64, 1); win.hub.dismiss(); flip.end() })
            add("the dashboard is shut", () => {}, () => gone() && since > 900, () => rest("after the dashboard"))
            add("low", () => { pa.fake(18, 0) }, () => flip.t > 1.2, () => { win.dashboardRequested = true })
            add("the dashboard comes", () => {}, () => !flip.up, () => { if (flip.up) bad.push("it stays over the dashboard"); win.dashboardRequested = false; pa.fake(64, 1); win.hub.dismiss(); flip.end() })
            add("the dashboard is shut again", () => {}, () => gone() && since > 900, () => rest("after the dashboard 2"))
            add("a clock on the island", () => { QsSingletons.Flags.islandTime = true; QsSingletons.Flags.islandRestClock = NotchRestJs.LOOKS[0] }, () => since > 700, () => { film = []; pa.fake(18, 0) })
            add("over the clock", () => {}, held, () => { if (flip.bot) bad.push("a bot, where a clock was"); says("over the clock", "Low Battery | Plug in soon | 18%"); win.hub.dismiss() })
            add("the clock is back", () => {}, gone, () => { rest("the clock"); outline("over the clock"); QsSingletons.Flags.islandTime = false; pa.fake(64, 1); win.hub.dismiss(); flip.end() })
            add("no movement", () => { NativeSettings.SettingsPreferences.accessibility.reduceMotion = true }, () => since > 700 && !flip.up, () => { if (!flip.still) bad.push("not still"); film = []; pa.fake(18, 0) })
            add("there at once", () => {}, () => since > 120, () => { says("at once", "Low Battery | Plug in soon | 18%"); if (new Set(film.map(f => Math.round(f.w))).size > 2) bad.push("no movement, yet it grows bit by bit"); win.hub.dismiss() })
            add("gone at once", () => {}, () => since > 60 && !flip.up && pill.opacity > 0.9, () => rest("gone at once"))
        }
        Component.onCompleted: begin.start()
    }
    ShaderEffectSource { id: shot; x: 0; y: 300; width: stage.width + 40; height: stage.height + 8; sourceRect: Qt.rect(-20, 0, width, height); live: true; visible: !!Quickshell.env("SHOT") }
    FrameAnimation { running: true; onTriggered: probe.shoot() }
    Timer { id: begin; interval: 3600; onTriggered: { const f = QsSingletons.Flags; f.islandTime = false; probe.plan(); next.go() } }
    Timer { id: next; interval: 16; repeat: true
        property real from: 0
        function go() { console.log("AT " + probe.steps[probe.step][0]); from = Date.now(); probe.since = 0; try { probe.steps[probe.step][1]() } catch (e) { probe.bad.push(probe.steps[probe.step][0] + ": " + e) } start() }
        onTriggered: { const s = probe.steps[probe.step]; probe.since = Date.now() - from; const late = probe.since > 7000; if (!late && !s[2]()) return; stop()
            if (late) probe.bad.push(s[0] + ": did not come (t " + flip.t + ", " + win.hub.kind + ")"); else try { s[3]() } catch (e) { probe.bad.push(s[0] + ": " + e) }
            if (++probe.step < probe.steps.length && probe.bad.length < 12) return go(); console.log("RESULT " + (probe.bad.length ? "bad " + probe.bad.join(" ;; ") : "ok") + " | " + probe.ways + win.middleSize.w + "x" + win.middleSize.h); Qt.quit() } }
''' + mark))
P
one() { # NAME SHAPE MIDDLE PART
    local t="$tmp/$1-$4"; mkdir -p "$t/home/.config/yemi-shell/rosa" "$t/home/.cache" "$t/state/quickshell"; mkdir -m 700 "$t/run"; cp -a "$tmp/q" "$t/q"
    echo '{"barStyle":"mac","schemaVersion":1}' > "$t/state/quickshell/flags.json"; echo "{\"style\":{\"surfaceMode\":\"$2\"}}" > "$t/home/.config/yemi-shell/rosa/island.json"
    echo "PART=$4 QT_QPA_PLATFORM=wayland timeout 100 quickshell -p '$t/q/shell.qml' > '$t/log' 2>&1" > "$t/go.sh"
    env -u WAYLAND_DISPLAY -u DISPLAY -u HYPRLAND_INSTANCE_SIGNATURE -u NIRI_SOCKET HOME="$t/home" XDG_CONFIG_HOME="$t/home/.config" XDG_CACHE_HOME="$t/home/.cache" XDG_STATE_HOME="$t/state" \
        XDG_RUNTIME_DIR="$t/run" QML_IMPORT_PATH="$plugin" SHOT="${SHOT:+$SHOT/$1}" timeout 110 setpriv --no-new-privs dbus-run-session -- kwin_wayland --virtual --width 1920 --height 1080 --no-lockscreen --no-global-shortcuts \
        --exit-with-session "bash $t/go.sh" > "$t/kwin" 2>&1
    local log; log="$(sed -E 's/\x1b\[[0-9;]*m//g' "$t/log" 2>/dev/null)"
    grep -E "IslandWindow|IslandPill|notchflip|notchpower|PowerAlerts" <<<"$log" | grep -E "is not a type|ReferenceError|TypeError|Unable to assign|Binding loop|Cannot" | sort -u | head -5 | cut -c1-300 | grep . && { echo "FAIL $1 $4"; grep RESULT <<<"$log" | cut -c1-1500; return 1; }
    grep -qF "RESULT ok | $([ "$4" = flips ] && echo "roll card clock drum ")$3" <<<"$log" && { echo "ok $1 $4"; return 0; }
    echo "FAIL $1 $4"; grep "AT " <<<"$log" | tail -1; grep -E "RESULT|caused by|is not a type|ERROR" <<<"$log" | tail -6 | cut -c1-2500; tail -4 <<<"$log" | cut -c1-300; tail -3 "$t/kwin" | cut -c1-300; return 1
}
[ -n "${SHOT:-}" ] && mkdir -p "$SHOT/notch" "$SHOT/capsule"
only="${ONLY:-notch capsule}"; a= b=
for part in ${PART:-flips rules}; do
    [[ $only == *notch* ]] && { one notch notch 440x97 $part & a="$a $!"; }
    [[ $only == *capsule* ]] && { one capsule island 344x78 $part & b="$b $!"; }
done
fail=0; for p in $a $b; do wait "$p" || fail=1; done
[ "$fail" = 0 ] && echo "notchflip: ok" || echo "notchflip: FAILED"
exit "$fail"
