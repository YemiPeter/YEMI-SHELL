#!/usr/bin/env bash
# The bot changes the workspace on the closed island (owner, 2026-12-29; docs/ISLAND-PILL.md, Workspaces; qi/yemi/notchdesk): the real island
# window (Island.qml, IslandWindow.qml) in the Mac style, in a throwaway home, on an invisible screen of its own (KWin's virtual one), the notch
# and the capsule at the same time. The changes are pretend ones (Island.deskTurned), no workspace of this computer is touched.
#  - each of the four tricks, forward and back: the outline stands still on every frame, the bot starts and ends where it rests, one number at
#    the end, right beside the bot and inside; then nothing is left;
#  - quickly on is one trick; a message, the battery or the dashboard takes the island at once; over the clock and the music the bot comes and goes;
#  - a long name; without the bot; switched while the island is hidden; no movement: the number at once.
# SHOT=<dir> saves pictures; ONLY=notch runs one of the two, PART=tricks or rules one half. Without KWin the test is skipped.
#   bash quickshell/tests/qml/notchdesk.sh        exit 0 = pass
set -u
command -v kwin_wayland dbus-run-session >/dev/null || { echo "SKIP notchdesk (no kwin_wayland)"; exit 0; }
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
        function shoot() { const a = surface.mapToItem(null, 0, 0), b = find(desk, "deskBot"); film.push({ x: a.x, y: a.y, w: surface.width, h: surface.height, r: surface.corner, up: desk.up, bot: b && desk.keep === 1 && desk.opacity > 0.99 ? b.mapToItem(surface, b.width / 2, b.height / 2).x : -1, two: pill.visible && pill.opacity > 0.05 && desk.up && desk.opacity > 0.05 && desk.bot }) }
        function rests() { const b = find(pill, "botFace"); return b ? b.mapToItem(surface, b.width / 2, b.height / 2).x : -1 }
        function rest(why) { if (desk.up || desk.pending) bad.push(why + ": still there"); if (!pill.visible || pill.opacity < 0.9) bad.push(why + ": nothing on the island") }
        function outline(why) { const z = win.closedSize; if (film.length < 20) bad.push(why + ": only " + film.length + " frames"); for (const f of film) if (Math.abs(f.w - z.w) > 0.6 || Math.abs(f.h - z.h) > 0.6 || Math.abs(f.r - z.r) > 0.6 || Math.abs(f.x - film[0].x) > 0.6 || Math.abs(f.y - film[0].y) > 0.1) { bad.push(why + ": the island moves: " + JSON.stringify(f)); break }
            if (film.some(f => f.two)) bad.push(why + ": two bots") }
        function says(why, want, ways) { const n = find(desk, "deskNow"), o = find(desk, "deskOld"), b = find(desk, "deskBot"); if (!n) return bad.push(why + ": no number"); if (n.text !== want) bad.push(why + ": " + n.text); if (o) bad.push(why + ": the old number too")
            const A = n.mapToItem(surface, 0, 0), Z = n.mapToItem(surface, n.width, n.height), e = b ? b.mapToItem(surface, 0, 0).x : surface.width; if (A.x < 8 || Z.x > e + 1 || A.y < 1 || Z.y > surface.height - 1 || (b && Math.abs(e - Z.x - 13) > 7)) bad.push(why + ": the number is not beside the bot: " + [A.x, Z.x, e]); if (n.opacity < 0.98 || Math.abs(n.scale - 1) > 0.02) bad.push(why + ": not settled")
            if (pill.visible && pill.opacity > 0.01) bad.push(why + ": the closed island under it") }
        function add(n, go, until, check) { steps.push([n, go, until, check || (() => {})]) }
        function turn(a, b, d) { win.hub.deskTurned(a, b, d === undefined ? 1 : d) }
        function settled() { return desk.up && desk.since > 1.2 } function gone() { return !desk.up && since > 300 && pill.opacity > 0.95 }
        function plan() {
            add("at rest", () => {}, () => since > 700, () => { rest("at rest"); snap("rest") })
            if (Quickshell.env("PART") === "tricks") { let x = -1; for (const w of ["spell", "bomb", "bump", "swallow"]) for (const d of [1, -1]) { const why = w + (d < 0 ? " back" : "")
                add(why, () => { x = rests(); film = []; desk.want = w; turn(d > 0 ? "1" : "2", d > 0 ? "2" : "1", d) }, () => desk.a > 0.4, () => { if (desk.way !== w || !desk.bot) bad.push(why + ": " + desk.way + " " + desk.bot); snap(why) })
                add(why + " done", () => {}, settled, () => { says(why, d > 0 ? "2" : "1"); snap(why + " done") })
                add(why + " over", () => {}, gone, () => { rest(why); outline(why); if (desk.children.some(c => c.item)) bad.push(why + ": something is left"); const b = film.filter(f => f.bot >= 0).map(f => f.bot); if (b.length < 40 || Math.abs(b[0] - x) > 0.6 || Math.abs(b[b.length - 1] - x) > 0.6) bad.push(why + ": the bot does not start and end at its place: " + [b.length, b[0], b[b.length - 1], x]); ways += why.replace(" ", "-") + " " }) }
                return }
            add("quickly on", () => { film = []; desk.want = "bomb"; turn("1", "2") }, () => desk.a > 0.2, () => turn("2", "3"))
            add("and on", () => {}, () => desk.a > 0.65, () => { if (desk.run.from !== "1" || desk.run.to !== "3" || desk.since > 0.6) bad.push("quickly on: " + JSON.stringify(desk.run)); turn("3", "4") })
            add("one trick", () => {}, settled, () => { says("one trick", "4"); turn("4", "3", -1) })
            add("later: the next trick", () => {}, () => desk.a > 0.05 && desk.a < 0.4, () => { if (desk.run.from !== "4" || desk.run.to !== "3") bad.push("the next trick: " + JSON.stringify(desk.run)) })
            add("quickly over", () => {}, gone, () => { rest("quickly"); outline("quickly") })
            add("a message", () => { turn("1", "2") }, () => desk.a > 0.3, () => win.hub.flash("keys", "", "US", -1, true))
            add("takes the island", () => {}, () => since > 330, () => { if (desk.up || pill.opacity < 0.5) bad.push("it stays over a message"); turn("2", "3"); if (desk.up || desk.pending) bad.push("it comes over a message"); win.hub.dismiss() })
            add("the message goes", () => {}, () => since > 700, () => rest("after the message"))
            add("the battery", () => { turn("1", "2") }, () => desk.a > 0.3, () => QsSvc.PowerAlerts.fake(18, 0))
            add("takes it too", () => {}, () => flip.t > 1.5, () => { if (desk.up) bad.push("it stays over the battery"); win.hub.dismiss() })
            add("the battery goes", () => {}, () => !flip.up && gone(), () => { rest("after the battery"); QsSvc.PowerAlerts.fake(64, 1); win.hub.dismiss(); flip.end() })
            add("the dashboard", () => { flip.end(); turn("1", "2") }, () => desk.a > 0.3, () => { win.dashboardRequested = true })
            add("the dashboard comes", () => {}, () => win.dashboardCover && since > 900, () => { if (desk.up) bad.push("it stays under the dashboard"); turn("2", "3"); if (desk.wanted) bad.push("it comes under the dashboard"); win.dashboardRequested = false })
            add("the dashboard goes", () => {}, () => gone() && since > 1200, () => rest("after the dashboard"))
            add("a long name", () => { film = []; turn("1", "Pictures and other things") }, settled, () => { const n = find(desk, "deskNow"); says("a long name", "Pictures and other things"); if (!n.truncated) bad.push("a long name: not cut"); snap("name") })
            add("a long name over", () => {}, gone, () => { outline("a long name"); QsSingletons.Flags.islandTime = true })
            add("the clock", () => {}, () => since > 900 && !pill.faceUp, () => { film = []; turn("1", "2") })
            add("over the clock", () => {}, settled, () => { if (desk.bot) bad.push("a bot, where a clock was"); says("over the clock", "2"); snap("clock") })
            add("the clock is back", () => {}, gone, () => { rest("the clock"); outline("over the clock"); QsSingletons.Flags.islandTime = false })
            add("without the bot", () => { QsSingletons.Flags.islandBot = false }, () => since > 500, () => { film = []; turn("1", "2") })
            add("only the number", () => {}, settled, () => { const n = find(desk, "deskNow"); says("without the bot", "2"); if (n && Math.abs(n.mapToItem(surface, n.width / 2, 0).x - surface.width / 2) > 1) bad.push("without the bot: not in the middle"); if (find(desk, "deskBot")) bad.push("a bot, switched off"); snap("nobot") })
            add("only the number goes", () => {}, () => !desk.up, () => { outline("without the bot"); QsSingletons.Flags.islandBot = true })
            add("hidden", () => { IslandBus.locked = true }, () => since > 900, () => { turn("1", "2"); if (desk.up || !desk.pending) bad.push("hidden: " + desk.up) })
            add("it comes out", () => { IslandBus.locked = false }, () => desk.up && desk.since > 1.2, () => says("it comes out", "2"))
            add("out and over", () => {}, gone, () => { rest("after hiding"); IslandBus.locked = true })
            add("hidden for long", () => {}, () => since > 900, () => turn("2", "3"))
            add("forgotten", () => {}, () => since > 1700, () => { if (desk.wanted) bad.push("it waits for ever"); IslandBus.locked = false })
            add("nothing comes", () => {}, () => since > 1300, () => rest("nothing comes"))
            add("no movement", () => { NativeSettings.SettingsPreferences.accessibility.reduceMotion = true }, () => since > 700, () => { film = []; turn("1", "2") })
            add("there at once", () => {}, () => since > 60, () => { says("at once", "2"); if (!desk.still || desk.way !== "plain") bad.push("no movement: " + desk.way) })
            add("gone at once", () => {}, () => !desk.up, () => { if (since < 1500) bad.push("gone too soon: " + since); outline("no movement") })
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
            if (late) probe.bad.push(s[0] + ": did not come (a " + desk.a + ", since " + desk.since + ", " + win.hub.kind + ")"); else try { s[3]() } catch (e) { probe.bad.push(s[0] + ": " + e) }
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
    grep -E "IslandWindow|IslandPill|notchdesk|notchbot" <<<"$log" | grep -E "is not a type|ReferenceError|TypeError|Unable to assign|Binding loop|Cannot" | sort -u | head -5 | cut -c1-300 | grep . && { echo "FAIL $1 $4"; grep RESULT <<<"$log" | cut -c1-1500; return 1; }
    grep -qF "RESULT ok | $([ "$4" = tricks ] && echo "spell spell-back bomb bomb-back bump bump-back swallow swallow-back ")" <<<"$log" && { echo "ok $1 $4"; return 0; }
    echo "FAIL $1 $4"; grep "AT " <<<"$log" | tail -1; grep -E "RESULT|caused by|is not a type|ERROR" <<<"$log" | tail -6 | cut -c1-2500; tail -4 <<<"$log" | cut -c1-300; tail -3 "$t/kwin" | cut -c1-300; return 1
}
[ -n "${SHOT:-}" ] && mkdir -p "$SHOT/notch" "$SHOT/capsule"
only="${ONLY:-notch capsule}"; a= b=
for part in ${PART:-tricks rules}; do
    [[ $only == *notch* ]] && { one notch notch 440x97 $part & a="$a $!"; }
    [[ $only == *capsule* ]] && { one capsule island 344x78 $part & b="$b $!"; }
done
fail=0; for p in $a $b; do wait "$p" || fail=1; done
[ "$fail" = 0 ] && echo "notchdesk: ok" || echo "notchdesk: FAILED"
exit "$fail"
