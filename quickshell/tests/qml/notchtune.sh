#!/usr/bin/env bash
# Music on the closed island (owner, 2026-12-29; docs/ISLAND-PILL.md, Music; qi/yemi/notchtune): the real island window in the Mac style, in a
# throwaway home, on an invisible screen of its own (KWin's virtual one), the notch and the capsule at the same time. The player is a pretend one.
#  - song: the bot reacts, its eyes become two of the bars, the island opens and says what plays, then is small: on every frame the outline stays in
#    its place and only grows; the next song only swaps, small, also when the player was away for a moment between them; pause and next do it and nothing else; paused the bars lie down, then the bot is back; the
#    same song again is not said twice; a cover that comes late is no new song;
#  - rules: a long name is cut; the volume, the battery and a timer take the island and give it back, small; so does the dashboard; the pointer keeps
#    it open; over a clock; no movement: there at once.
# SHOT=<dir> saves pictures; ONLY=notch runs one of the two, PART=song or rules one half, STYLE=island the style of the island alone. Without KWin the test is skipped.
#   bash quickshell/tests/qml/notchtune.sh        exit 0 = pass
set -u
command -v kwin_wayland dbus-run-session >/dev/null || { echo "SKIP notchtune (no kwin_wayland)"; exit 0; }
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
mkdir -p "$tmp/art"; python3 -I - "$tmp/art" <<'P'
import struct, sys, zlib      # two plain covers, one warm and one cold
for n, a, b in ((1, (58, 23, 70), (255, 154, 90)), (2, (27, 42, 94), (207, 226, 255))):
    rows = b"".join(b"\0" + bytes(int(a[c] + (b[c] - a[c]) * y / 63) for x in range(64) for c in range(3)) for y in range(64))
    k = lambda t, d: struct.pack(">I", len(d)) + t + d + struct.pack(">I", zlib.crc32(t + d))
    open(f"{sys.argv[1]}/{n}.png", "wb").write(b"\x89PNG\r\n\x1a\n" + k(b"IHDR", struct.pack(">IIBBBBB", 64, 64, 8, 2, 0, 0, 0)) + k(b"IDAT", zlib.compress(rows)) + k(b"IEND", b""))
P
python3 -I - "$tmp/q/qi/rosa/overlays/IslandWindow.qml" <<'P'
import sys
p = sys.argv[1]; s = open(p).read(); mark = '    MorphSpring {\n        id: morph\n'; assert s.count(mark) == 1
open(p, 'w').write(s.replace(mark, '''    // the test, inside the window so that it can see everything
    QtObject { id: man      // a pretend player: nothing real is asked or told
        property bool isPlaying: false; property string trackTitle: ""; property string trackArtist: ""; property bool canTogglePlaying: true; property bool canGoNext: true; property bool canGoPrevious: true
        property string identity: "Pretend"; property string trackArtUrl: ""; property bool positionSupported: false; property bool lengthSupported: false; property real length: 0; property real position: 0; property bool canSeek: false
        property int toggles: 0; property int nexts: 0
        function togglePlaying() { toggles++; isPlaying = !isPlaying } function next() { nexts++; song("Paper Boats", "Ada Rowe", 2) } function previous() {}
        function song(t, a, art) { trackTitle = t; trackArtist = a; if (art) tune.art = "file://" + Quickshell.env("ART") + "/" + art + ".png"; if (art) tune.tint = ["", "#ff9a5a", "#7fb4ff"][art] } }
    QtObject { id: probe
        property var bad: []; property int step: 0; property var steps: []; property real since: 0; property var film: []; property int shots: 0
        function find(i, n) { if (!i || !i.visible) return null; if (i.objectName === n) return i; for (const c of i.children || []) { const x = find(c, n); if (x) return x } return null }
        function snap(n) { const d = Quickshell.env("SHOT"); if (d) (shot.sourceItem = stage, shot).grabToImage(r => r.saveToFile(d + "/" + n + ".png")) }
        function shoot() { const a = surface.mapToItem(null, 0, 0); film.push({ x: a.x + surface.width / 2, y: a.y, w: surface.width, h: surface.height, p: tune.p, s: tune.s, up: tune.up, pill: pill.visible && pill.opacity > 0.01 }) }
        function size(why, z) { if (Math.abs(surface.width - z.w) > 1 || Math.abs(surface.height - z.h) > 1 || Math.abs(surface.corner - z.r) > 1) bad.push(why + ": " + [surface.width, surface.height, surface.corner].map(v => Math.round(v * 10) / 10)) }
        function rest(why) { if (tune.up) bad.push(why + ": still there"); size(why, win.closedSize); if (!pill.visible || pill.opacity < 0.9) bad.push(why + ": nothing on the island") }
        function box(n) { const i = find(tune, n); if (!i) return null; const a = i.mapToItem(surface, 0, 0), b = i.mapToItem(surface, i.width, i.height); return { l: a.x, t: a.y, r: b.x, b: b.y, i: i } }
        function small(why) { size(why, win.closedSize); if (!tune.up || tune.s !== 0 || tune.p !== 1 || tune.keep !== 1 || tune.opacity < 0.99) return bad.push(why + ": not the small music " + [tune.up, tune.s, tune.p, tune.keep, tune.opacity])
            const c = box("musicCover"), a = box("musicBar0"), b = box("musicBar4"), z = win.closedSize; if (!c || !a || !b) return bad.push(why + ": something is missing")
            if (c.l < 7 || c.l > 18 || c.r > 45 || c.t < 3 || c.b > z.h - 3) bad.push(why + ": the cover " + [c.l, c.t, c.r, c.b]); if (a.l < z.w - 60 || b.r > z.w - 12) bad.push(why + ": the bars " + [a.l, b.r])
            if (find(tune, "musicTitle") || find(tune, "musicPause")) bad.push(why + ": words on the small one"); if (pill.visible) bad.push(why + ": the closed island under it") }
        function says(why, title, artist) { size(why, win.middleSize); const T = box("musicNames"), t = T && find(T.i, "musicTitle"), u = T && find(T.i, "musicArtist"), c = box("musicCover"), k = box("musicPause"), n = box("musicNext"), m = win.middleSize
            if (!t || !c || !k || !n) return bad.push(why + ": something is missing"); if (t.text !== title || (u ? u.text : "") !== artist) bad.push(why + ": " + t.text + " | " + (u && u.text))
            if (!(k.l - T.l >= t.contentWidth && k.r < n.l && n.r < m.w - 10 && c.l > 8)) bad.push(why + ": from left to right " + [c.l, c.r, T.l, T.l + t.contentWidth, k.l, n.r].map(Math.round))
            for (const b of [T, c, k, n]) if (b.t < 3 || b.b > m.h - 3) bad.push(why + ": not inside " + [b.t, b.b])
            if (win.attachedNotch !== !!find(tune, "musicBar2")) bad.push(why + ": the bars, open") }
        function outline(why) { const z = win.closedSize, m = win.middleSize; if (film.length < 15) bad.push(why + ": only " + film.length + " frames")
            for (const k of ["x", "y"]) { const a = film.map(f => f[k]); if (Math.max(...a) - Math.min(...a) > 0.6) bad.push(why + ": moves, " + k) }
            for (const [k, lo, hi] of [["w", z.w, m.w], ["h", z.h, m.h]]) { const a = film.map(f => f[k]); if (Math.min(...a) < lo - 1 || Math.max(...a) > hi + 1) bad.push(why + ": " + k + " from " + Math.min(...a) + " to " + Math.max(...a)) }
            if (film.some(f => f.up && f.pill)) bad.push(why + ": the closed island shows under it") }
        function tap(n) { const b = find(tune, n), q = b ? b.mapToItem(null, b.width / 2, b.height / 2) : Qt.point(0, 0); return tune.press(q) }
        function anew(t, a, art) { man.isPlaying = false; tune.end(); tune.endedAt = 0; man.song(t, a, art); man.isPlaying = true }      // music starts, after a long time without
        function add(n, go, until, check) { steps.push([n, go, until, check || (() => {})]) }
        function open() { return tune.s >= 0.95 && tune.c === 0 && tune.swap === 1 } function shutNow() { return tune.up && tune.s === 0 && tune.p === 1 && tune.keep === 1 && since > 200 && Math.abs(surface.width - win.closedSize.w) < 0.6 } function gone() { return !tune.up && since > 200 }
        function plan() {
            const F = QsSingletons.Flags;
            add("at rest", () => { Media.player = man; win.hub.mediaReady = false; F.islandFaceScripts = {} }, () => since > 500, () => rest("at rest"))
            if (Quickshell.env("PART") === "rules") return rules();
            add("music starts", () => { film = []; man.song("Night Drive", "The Lanterns", 1); man.isPlaying = true }, () => pill.closedBot.mood === "excited" || tune.up, () => { if (F.barStyle === "mac" && (tune.up || !pill.faceUp)) bad.push("it does not wait for the bot") })
            add("the eyes", () => {}, () => tune.p > 0.1, () => { if (tune.bot !== (F.barStyle === "mac")) bad.push("it does not start from the bot"); if (tune.s !== 0) bad.push("it opens before the bars are there") })
            add("it says what plays", () => {}, open, () => { says("it says what plays", "Night Drive", "The Lanterns"); outline("it opens"); snap("open"); film = [] })
            add("and gets small", () => {}, () => since > 3000 && shutNow(), () => { small("and gets small"); outline("it shuts"); if (since > 6500) bad.push("open for " + since); snap("small") })
            add("the bars dance", () => { probe.film = []; probe.was = find(tune, "musicBar1").height }, () => since > 500, () => { if (Math.abs(find(tune, "musicBar1").height - probe.was) < 0.05) bad.push("the bars stand still") })
            add("the cover comes late", () => { man.trackArtist = "The Lanterns "; tune.art = "file://" + Quickshell.env("ART") + "/2.png" }, () => since > 700, () => { small("the cover comes late"); if (!String(tune.cur.art).endsWith("2.png")) bad.push("the late cover is not there") })
            add("the next song", () => { film = []; man.next() }, () => tune.swap > 0.3 && tune.swap < 0.9, () => { if (tune.old.title !== "Night Drive" || tune.cur.title !== "Paper Boats") bad.push("the swap: " + tune.old.title + ", " + tune.cur.title); snap("swap") })
            add("and stays small", () => {}, () => since > 1800, () => { small("the next song"); if (tune.cur.title !== "Paper Boats") bad.push("the next one: " + tune.cur.title); if (film.some(f => f.s > 0 || Math.abs(f.w - win.closedSize.w) > 1)) bad.push("it opens for the next song") })
            add("the player away for a moment", () => { Media.player = null }, gone)
            add("between two songs", () => { film = []; man.song("Third", "Somebody", 1); Media.player = man }, () => since > 2600 && shutNow(), () => { small("between two songs"); if (film.some(f => f.s > 0)) bad.push("it opens again between two songs") })
            add("open, for the keys", () => anew("Night Owl", "The Lanterns", 1), open)
            add("a press on next", () => { man.nexts = 0; if (!tap("musicNext")) bad.push("next is not pressed") }, () => since > 60, () => { if (man.nexts !== 1 || man.toggles !== 0) bad.push("next: " + man.nexts); if (win.dashboardRequested) bad.push("a press on a key opens the dashboard"); if (tune.press(Qt.point(5, 5))) bad.push("a press beside the keys counts") })
            add("it stays open for it", () => {}, () => since > 1200 && tune.swap === 1, () => { says("next, pressed", "Paper Boats", "Ada Rowe"); snap("next") })
            add("a press on pause", () => { if (!tap("musicPause")) bad.push("pause is not pressed") }, () => since > 500, () => { if (man.toggles !== 1 || man.isPlaying) bad.push("pause: " + man.toggles); if (!tune.up || tune.alive !== 0 || find(tune, "musicPause").glyph !== "play") bad.push("paused, but it does not show"); if (win.attachedNotch && find(tune, "musicBar1").height > 3) bad.push("the bars do not lie down"); snap("paused") })
            add("it rests", () => {}, () => since > 200 && !tune.up, () => { rest("it rests"); if (F.barStyle === "mac" && pill.closedBot.opacity < 0.9) bad.push("the bot is not back") })
            add("the same song again", () => { film = []; man.isPlaying = true }, () => since > 2400 && shutNow(), () => { small("the same song again"); if (film.some(f => f.s > 0)) bad.push("the same song is said twice") })
            add("the player goes away", () => { Media.player = null }, gone, () => rest("the player goes away"))
        }
        property real was: 0
        function rules() {
            const F = QsSingletons.Flags;
            add("a long name", () => { F.islandFaceScripts = { music: { steps: [["happy", 1]], loop: false } }; man.song("A Very Long Name For A Song That Nobody Could Ever Fit On An Island", "And The Longest Band Name There Is, With Friends", 1); man.isPlaying = true }, open, () => { size("a long name", win.middleSize); const t = find(box("musicNames").i, "musicTitle"); if (!t.truncated) bad.push("a long name is not cut"); if (box("musicNames").l + t.width > box("musicPause").l - 5) bad.push("a long name runs into the keys"); snap("long") })
            add("the volume for a blink", () => { win.hub.flash("osd", "", "40%", 0.4, true) }, () => tune.keep < 0.9, () => { if (tune.keep === 0) bad.push("too late for a blink"); win.hub.dismiss() })
            add("after the blink", () => {}, shutNow, () => small("after the blink"))
            add("open again", () => anew("Another", "Somebody", 1), open)
            add("the volume", () => { win.hub.flash("osd", "", "40%", 0.4, true) }, () => win.hub.kind === "osd" && since > 500, () => { if (tune.opacity > 0.01 || win.hub.kind !== "osd" || !pill.visible) bad.push("the volume does not show over the music"); win.hub.dismiss() })
            add("back, small", () => { film = [] }, shutNow, () => { small("after the volume"); if (film.some(f => f.s > 0)) bad.push("it opens again after the volume") })
            add("the battery", () => { QsSvc.PowerAlerts.fake(64, 0); QsSvc.PowerAlerts.fake(64, 1) }, () => flip.t >= 3 && flip.t < 3.5, () => { if (tune.opacity > 0.01) bad.push("the music over the battery"); size("the battery", win.middleSize); win.hub.dismiss() })
            add("after the battery", () => {}, () => !flip.up && shutNow(), () => small("after the battery"))
            add("the dashboard", () => { film = []; anew("Paper Boats", "Ada Rowe", 2) }, open, () => { win.expandCompactActivity(); film = [] })
            add("over it", () => {}, () => win.dashboardCover && since > 1100 && (tune.s === 0 || since > 3000), () => { if (tune.s !== 0) bad.push("open under the dashboard"); man.song("Third", "Somebody", 1); if (!win.dashboardRequested) bad.push("a press beside the keys does not open the dashboard") })
            add("the dashboard shuts", () => {}, () => since > 600, () => { film = []; win.dashboardRequested = false })
            add("small under it", () => {}, () => !win.dashboardCover && since > 700, () => { small("after the dashboard"); if (tune.cur.title !== "Third") bad.push("the song of the dashboard: " + tune.cur.title); if (film.some(f => f.s > 0)) bad.push("a song picked in the dashboard is said again") })
            add("the pointer on it", () => { win.pointerIn = true; anew("Fourth", "Somebody", 1) }, () => since > 6500, () => { says("the pointer on it", "Fourth", "Somebody"); win.pointerIn = false })
            add("the pointer leaves", () => {}, shutNow, () => small("the pointer leaves"))
            add("a timer beside it", () => { Timers.localItems = [{ id: "t1", label: "Tea", total: 7200, endsAt: Date.now() + 5000000, left: 5000, running: true, ringing: false, muted: true }] }, () => since > 700, () => { if (tune.opacity > 0.01) bad.push("the music over a timer"); if (!stage.minimalOn) bad.push("no circle beside the timer"); Timers.localItems = [] })
            add("the timer is over", () => {}, shutNow, () => small("the timer is over"))
            add("over a clock", () => { man.isPlaying = false; tune.end(); tune.endedAt = 0; F.islandTime = true; F.islandRestClock = NotchRestJs.LOOKS[0] }, () => since > 700, () => { rest("the clock"); film = []; man.song("Fifth", "Somebody", 2); man.isPlaying = true })
            add("from a clock", () => {}, open, () => { if (tune.bot) bad.push("a bot, where a clock was"); says("from a clock", "Fifth", "Somebody"); man.isPlaying = false })
            add("the clock is back", () => {}, gone, () => { rest("the clock is back"); F.islandTime = false })
            add("no movement", () => { NativeSettings.SettingsPreferences.accessibility.reduceMotion = true }, () => since > 500, () => { if (!tune.still) bad.push("not still"); film = []; tune.endedAt = 0; man.song("Sixth", "Somebody", 1); man.isPlaying = true })
            add("there at once", () => {}, () => tune.up && since > 120, () => { says("at once", "Sixth", "Somebody"); if (new Set(film.map(f => Math.round(f.w))).size > 2) bad.push("no movement, yet it grows bit by bit"); probe.was = tune.width })
            add("small at once", () => {}, shutNow, () => { small("small at once"); if (new Set(film.map(f => Math.round(f.w))).size > 2) bad.push("no movement, yet it shrinks bit by bit"); man.isPlaying = false; Media.player = null })
            add("gone at once", () => {}, gone, () => rest("gone at once"))
        }
        Component.onCompleted: begin.start()
    }
    ShaderEffectSource { id: shot; x: 0; y: 300; width: stage.width + 40; height: stage.height + 8; sourceRect: Qt.rect(-20, 0, width, height); live: true; visible: !!Quickshell.env("SHOT") }
    FrameAnimation { running: true; onTriggered: probe.shoot() }
    Timer { id: begin; interval: 3600; onTriggered: { QsSingletons.Flags.islandTime = false; probe.plan(); next.go() } }
    Timer { id: next; interval: 16; repeat: true
        property real from: 0
        function go() { console.log("AT " + probe.steps[probe.step][0]); from = Date.now(); probe.since = 0; try { probe.steps[probe.step][1]() } catch (e) { probe.bad.push(probe.steps[probe.step][0] + ": " + e) } start() }
        onTriggered: { const s = probe.steps[probe.step]; probe.since = Date.now() - from; const late = probe.since > 10000; if (!late && !s[2]()) return; stop()
            if (late) probe.bad.push(s[0] + ": did not come (" + [tune.up, tune.p, tune.s, tune.c, tune.keep, tune.playing, tune.free, tune.script, win.hub.kind] + ")"); else try { s[3]() } catch (e) { probe.bad.push(s[0] + ": " + e) }
            if (++probe.step < probe.steps.length && probe.bad.length < 12) return go(); console.log("RESULT " + (probe.bad.length ? "bad " + probe.bad.join(" ;; ") : "ok") + " | " + win.middleSize.w + "x" + win.middleSize.h); Qt.quit() } }
''' + mark))
P
one() { # NAME SHAPE MIDDLE PART
    local t="$tmp/$1-$4"; mkdir -p "$t/home/.config/yemi-shell/rosa" "$t/home/.cache" "$t/state/quickshell"; mkdir -m 700 "$t/run"; cp -a "$tmp/q" "$t/q"
    echo "{\"barStyle\":\"${STYLE:-mac}\",\"schemaVersion\":1}" > "$t/state/quickshell/flags.json"; echo "{\"style\":{\"surfaceMode\":\"$2\"}}" > "$t/home/.config/yemi-shell/rosa/island.json"
    echo "PART=$4 QT_QPA_PLATFORM=wayland timeout 75 quickshell -p '$t/q/shell.qml' > '$t/log' 2>&1" > "$t/go.sh"
    env -u WAYLAND_DISPLAY -u DISPLAY -u HYPRLAND_INSTANCE_SIGNATURE -u NIRI_SOCKET HOME="$t/home" XDG_CONFIG_HOME="$t/home/.config" XDG_CACHE_HOME="$t/home/.cache" XDG_STATE_HOME="$t/state" \
        ART="$tmp/art" XDG_RUNTIME_DIR="$t/run" QML_IMPORT_PATH="$plugin" SHOT="${SHOT:+$SHOT/$1}" timeout 85 setpriv --no-new-privs dbus-run-session -- kwin_wayland --virtual --width 1920 --height 1080 --no-lockscreen --no-global-shortcuts \
        --exit-with-session "bash $t/go.sh" > "$t/kwin" 2>&1
    local log; log="$(sed -E 's/\x1b\[[0-9;]*m//g' "$t/log" 2>/dev/null)"
    grep -E "IslandWindow|IslandPill|notchtune" <<<"$log" | grep -E "is not a type|ReferenceError|TypeError|Unable to assign|Binding loop|Cannot" | sort -u | head -5 | cut -c1-300 | grep . && { echo "FAIL $1 $4"; grep RESULT <<<"$log" | cut -c1-1500; return 1; }
    grep -qF "RESULT ok | $3" <<<"$log" && { echo "ok $1 $4"; return 0; }
    echo "FAIL $1 $4"; grep "AT " <<<"$log" | tail -1; grep -E "RESULT|caused by|is not a type|ERROR" <<<"$log" | tail -6 | cut -c1-2500; tail -4 <<<"$log" | cut -c1-300; tail -3 "$t/kwin" | cut -c1-300; return 1
}
grep -qF "if(tune.press(point.scenePosition)){handledPress=true;return}" "$qs_root/qi/rosa/overlays/IslandWindow.qml" || { echo "a press on the island does not reach the keys"; exit 1; }
[ -n "${SHOT:-}" ] && mkdir -p "$SHOT/notch" "$SHOT/capsule"
only="${ONLY:-notch capsule}"; a= b=
for part in ${PART:-song rules}; do
    [[ $only == *notch* ]] && { one notch notch 440x97 $part & a="$a $!"; }
    [[ $only == *capsule* ]] && { one capsule island 344x78 $part & b="$b $!"; }
done
fail=0; for p in $a $b; do wait "$p" || fail=1; done
[ "$fail" = 0 ] && echo "notchtune: ok" || echo "notchtune: FAILED"
exit "$fail"
