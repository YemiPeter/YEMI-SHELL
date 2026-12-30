#!/usr/bin/env bash
# The 38 designs of the closed island (owner, 2026-12-30: "Now build them"; docs/ISLAND-PILL.md, The 38 designs; qi/yemi/notchshow): the real island
# window in the Mac style, in a throwaway home, on an invisible screen of its own (KWin's virtual one), the notch and the capsule at the same time.
#  - designs: each of the 38 comes, opens (or stays small), and leaves; on every frame the outline stays in its place and only grows, never past its
#    middle size; every round key is where it is drawn and does its one thing; nothing of the closed island shows under it;
#  - rules: the real messages and what is really going on reach the right design; what runs comes back small and without its animation after a message;
#    the volume, the battery, the workspace and the dashboard take the island and give it back; a press opens it again; no movement: there at once.
# Nothing real is asked: no key does anything while the designs are pretend ones, and the rules only use pretend timers and messages.
# SHOT=<dir> saves pictures; ONLY=notch runs one of the two, PART=d1, d2, d3 (a third of the designs) or rules one part, KIND=timer one design, STYLE=island the style of the island alone. Without KWin the test is skipped.
#   bash quickshell/tests/qml/notchshow.sh        exit 0 = pass
set -u
command -v kwin_wayland dbus-run-session >/dev/null || { echo "SKIP notchshow (no kwin_wayland)"; exit 0; }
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
mkdir -p "$tmp/art/Pictures"; python3 -I -c 'import struct, sys, zlib
k = lambda t, d: struct.pack(">I", len(d)) + t + d + struct.pack(">I", zlib.crc32(t + d))
open(sys.argv[1], "wb").write(b"\x89PNG\r\n\x1a\n" + k(b"IHDR", struct.pack(">IIBBBBB", 64, 48, 8, 2, 0, 0, 0)) + k(b"IDAT", zlib.compress((b"\0" + bytes((90, 140, 220)) * 64) * 48)) + k(b"IEND", b""))' "$tmp/art/Pictures/a.png"      # a plain blue screenshot
python3 -I - "$tmp/q/qi/rosa/overlays/IslandWindow.qml" <<'P'
import sys
p = sys.argv[1]; s = open(p).read(); mark = '    MorphSpring {\n        id: morph\n'; assert s.count(mark) == 1
open(p, 'w').write(s.replace(mark, '''    // the test, inside the window so that it can see everything
    QtObject { id: probe
        property var bad: []; property int step: 0; property var steps: []; property real since: 0; property var film: []; property var did: []; property real mark: 0; property string words: ""
        readonly property var feed: win.hub.show
        readonly property var samples: ({
            clock: { now: new Date(2026, 11, 30, 14, 20), next: { at: "15:30", title: "Design review" }, hour: true }, timer: { left: 252, total: 600, label: "Tea" }, stopwatch: { ms: 83400, laps: 3, lapAt: 62000 },
            pomodoro: { left: 1122, total: 1500, phase: "work", done: 2, rounds: 4 }, meeting: { at: Date.now() + 290000, now: Date.now(), title: "Design review with a very long name nobody can fit", link: "https://meet.google.com/x" }, record: { secs: 84 },
            miccam: { app: "Zoom", cam: true, mic: true }, progress: { src: "download", name: "archlinux-2026.iso", part: 0.64, bytes: 1.2e9 }, dnd: { held: 3 }, awake: { left: 2820, total: 3600, end: Date.now() + 2820000 }, hot: { temp: 91, rpm: 4800 },
            timerdone: { label: "Tea", total: 600 }, alarm: { label: "Wake up", hour: 7, minute: 30, days: [1, 2, 3, 4, 5] }, reminder: { title: "Call the bank", startMs: Date.now() }, call: { name: "Ada Obi", app: "WhatsApp", live: false, letter: "A" },
            shot: { path: Quickshell.env("ART") + "/Pictures/a.png", home: Quickshell.env("ART") }, copied: {}, downloaded: { path: "/x/Downloads/holiday.zip", home: "/x", size: 84e6 }, command: { ok: true, secs: 134, line: "npm run build" }, printing: { jobs: 2, printer: "HP LaserJet" },
            updates: { count: 12, line: "firefox, linux and 10 more" }, recorded: { secs: 84, size: 24e6, path: "/x/a.mp4" }, crash: { name: "Blender" }, tray: { count: 3 }, caps: { on: true }, keys: { code: "FR", name: "French" }, route: { name: "WH-1000XM5", kind: "phones" },
            peri: { pct: 9, kind: "mouse" }, wall: {}, weather: { kind: "rain", mins: 20, chance: 80, temp: 17 }, away: { name: "Yemi", count: 3, events: 1, now: new Date(2026, 11, 30, 14, 20) }, wifi: { kind: "joined", name: "Home 5G", signal: 80 },
            bluetooth: { on: true, look: "earbuds", device: { name: "Pixel Buds", kind: "earbuds", battery: 80, parts: [{ tag: "L", level: 82 }, { tag: "R", level: 79 }] } }, waiting: { count: 3 }, vpn: { on: true }, usb: { name: "KINGSTON", used: 12e9, size: 32e9 }, sharing: { app: "Zoom" }, screen: { name: "Dell U2723", w: 2560, h: 1440, port: "HDMI" } })
        function snap(n) { const d = Quickshell.env("SHOT"); if (d) (shot.sourceItem = stage, shot).grabToImage(r => r.saveToFile(d + "/" + n + ".png")) }
        function shoot() { const a = surface.mapToItem(null, 0, 0); film.push({ x: a.x + surface.width / 2, y: a.y, w: surface.width, h: surface.height, up: show.hides, pill: pill.visible && pill.opacity > 0.02 }) }
        function size(why, z) { if (Math.abs(surface.width - z.w) > 1 || Math.abs(surface.height - z.h) > 1 || Math.abs(surface.corner - z.r) > 1) bad.push(why + ": " + [surface.width, surface.height, surface.corner].map(Math.round) + " not " + [z.w, z.h, z.r]) }
        function rest(why) { if (show.up) bad.push(why + ": " + show.cur + " is still there"); size(why, win.closedSize); if (!pill.visible || pill.opacity < 0.9) bad.push(why + ": nothing on the island") }
        function outline(why) { const z = win.closedSize, m = win.middleSize; if (film.length < 10) bad.push(why + ": only " + film.length + " frames")
            for (const k of ["x", "y"]) { const a = film.map(f => f[k]); if (Math.max(...a) - Math.min(...a) > 0.6) bad.push(why + ": moves, " + k) }
            for (const [k, lo, hi] of [["w", z.w, m.w], ["h", z.h, m.h]]) { const a = film.map(f => f[k]); if (Math.min(...a) < lo - 1 || Math.max(...a) > hi + 1) bad.push(why + ": " + k + " from " + Math.min(...a) + " to " + Math.max(...a)) }
            if (film.some(f => f.up && f.pill)) bad.push(why + ": the closed island shows under it") }
        function add(n, go, until, check) { steps.push([n, go, until, check || (() => {})]) }
        function steady() { return since > 120 && show.up && !show.leaving && show.clock.t > (show.wantOpen ? 2.6 : 1.5) && (show.wantOpen ? show.clock.op === 1 : show.clock.op === 0) && settled(show.wantOpen ? win.middleSize : win.closedSize) }
        function settled(z) { return Math.abs(surface.width - z.w) < 0.6 && Math.abs(surface.height - z.h) < 0.6 }
        function small() { return show.up && show.clock.op === 0 && !show.leaving && show.clock.t > 1.2 && settled(win.closedSize) }
        function gone() { return !show.up && since > 250 && settled(win.closedSize) }
        function key(n) { const p = show.place, a = show.keys.filter(k => k.k === n)[0]; return a ? show.mapToItem(null, (show.width - p.w * p.k) / 2 + a.x * p.k, a.y * p.k) : Qt.point(0, 0) }
        function only(k, d) { feed.pretendWith = d; feed.pretend = k }
        function plan() {
            add("at rest", () => { QsSingletons.Flags.islandFaceScripts = {} }, () => since > 500 && !show.up, () => rest("at rest"))
            if (Quickshell.env("PART") === "rules") return rules();
            const mine = Quickshell.env("KIND"), names = Object.keys(samples), third = +Quickshell.env("PART").slice(1), all = names.filter((k, i) => mine ? mine === k : i % 3 === third - 1);      // in three parts, at the same time
            if (names.length !== 38) bad.push(names.length + " designs, not 38");
            for (const k of all) {
                add(k, () => { film = []; only(k, samples[k]) }, steady, () => { const big = show.wantOpen; size(k, big ? win.middleSize : win.closedSize); outline(k + " comes"); snap(k)
                    if (big !== !["copied", "tray", "caps", "keys", "route", "peri", "wall", "wifi", "waiting", "vpn"].includes(k)) bad.push(k + ": open " + big)
                    if (pill.visible) bad.push(k + ": the closed island under it")
                    for (const q of big ? show.keys : []) { did = []; if (!show.press(key(q.k))) bad.push(k + ": " + q.k + " is not pressed"); if (did.join() !== k + " " + q.k) bad.push(k + ": the key " + q.k + " does " + did) }
                    if (big && show.press(Qt.point(show.mapToItem(null, 0, 0).x + 3, 3))) bad.push(k + ": a press beside the keys is a key"); film = [] })
                add(k + " leaves", () => { words = JSON.stringify(show.d); only("", null) }, () => { if (show.up && JSON.stringify(show.d) !== words && !/clock|awake|meeting|away/.test(k)) { bad.push(k + ": its words change while it leaves: " + JSON.stringify(show.d)); words = JSON.stringify(show.d) } return gone() }, () => { rest(k + " leaves"); outline(k + " leaves") })
            }
        }
        function timer(on) { Timers.localItems = on ? [{ id: "t1", label: "Tea", total: 7200, endsAt: Date.now() + 5000000, left: 5000, running: true, ringing: false, muted: true }] : [] }
        function says(kind, why) { if (show.cur !== kind) bad.push(why + ": " + (show.cur || "nothing") + " (" + feed.kind + "), not " + kind) }
        function rules() {
            const F = QsSingletons.Flags, H = win.hub;
            add("copies are said", () => IslandConfig.setStyle("srcClip", true), () => since > 600)
            add("the time", () => { film = []; F.islandTime = true; IslandConfig.setStyle("srcClock", true) }, () => show.cur === "clock" && since > 900, () => { says("clock", "the time"); outline("the time"); if (show.wantOpen) bad.push("the time opens by itself") })
            add("no time", () => { F.islandTime = false; IslandConfig.setStyle("srcClock", false) }, gone, () => rest("no time"))
            for (const [flash, kind, text, frac] of [["caps", "caps", ""], ["keys", "keys", "FR"], ["clip", "copied", ""], ["route", "route", "Speakers"], ["peri", "peri", "Mouse", 0.09], ["updates", "updates", "12"], ["away", "away", ""], ["shot", "shot", ""], ["download", "downloaded", "a.zip"], ["cmd", "command", ""], ["done", "command", "Copied to stick"], ["fail", "crash", "It did not open"], ["wall", "wall", ""], ["weather", "weather", ""], ["tray", "tray", ""], ["usb", "usb", ""], ["screen", "screen", ""], ["recorded", "recorded", ""]])
                { add("message " + flash, () => { H.flash(flash, "", text, frac === undefined ? -1 : frac, true) }, () => show.up && show.cur === kind || since > 1500, () => { says(kind, "the message " + flash); H.dismiss() }); add("after " + flash, () => {}, gone) }
            add("a timer", () => { film = []; timer(true) }, () => show.cur === "timer" && show.clock.op === 1, () => { outline("a timer"); snap("rule-timer"); if (pill.closedBot.visible && !show.botWas) bad.push("the bot does not make way") })
            add("then small", () => {}, small, () => { if (since < 1500) bad.push("the timer shuts after " + since); if (!show.resting) bad.push("small, yet not resting"); film = [] })
            add("a message over it", () => H.flash("caps", "", "", -1, true), () => show.cur === "caps" && show.clock.t > 1, () => { H.dismiss() })
            add("the timer is back", () => { film = [] }, () => show.cur === "timer" && since > 900, () => { size("the timer is back", win.closedSize); if (!show.clock.known) bad.push("the timer comes back like a new one"); if (film.some(f => f.w > win.closedSize.w + 1)) bad.push("the timer opens again after a message") })
            add("a press opens it", () => { win.expandCompactActivity() }, () => show.clock.op === 1 || since > 1500, () => { size("a press opens it", win.middleSize); if (win.dashboardRequested) bad.push("the first press opens the dashboard") })
            add("a press on pause", () => { did = []; show.press(key("pause")) }, () => since > 300, () => { if (did.join() !== "timer pause") bad.push("pause: " + did); if (win.dashboardRequested) bad.push("a key opens the dashboard"); if (show.cur !== "timer") bad.push("paused on the island, it leaves") })
            add("the second press", () => { win.expandCompactActivity() }, () => win.dashboardCover || since > 2500, () => { if (!win.dashboardRequested) bad.push("the second press does not open the dashboard") })
            add("the dashboard shuts", () => { win.dashboardRequested = false }, () => !win.dashboardCover && since > 900 && small(), () => { says("timer", "under the dashboard") })
            add("the volume over it", () => { H.flash("osd", "", "40%", 0.4, true) }, () => gauge.up && since > 700, () => { if (show.hides) bad.push("the timer under the volume"); size("the volume", win.closedSize); H.dismiss() })
            add("after the volume", () => { film = [] }, () => !gauge.up && show.cur === "timer" && since > 500, () => { if (film.some(f => f.w > win.closedSize.w + 1)) bad.push("the timer opens again after the volume") })
            add("the battery over it", () => { QsSvc.PowerAlerts.fake(64, 0); QsSvc.PowerAlerts.fake(64, 1) }, () => flip.t >= 3, () => { if (show.hides) bad.push("the timer under the battery"); size("the battery", win.middleSize); H.dismiss() })
            add("after the battery", () => {}, () => !flip.up && small(), () => says("timer", "after the battery"))
            add("a workspace", () => { H.deskTurned("1", "2", 1) }, () => since > 2600 && !desk.up, () => says("timer", "after the workspace"))
            add("the timer is over", () => timer(false), gone, () => rest("the timer is over"))
            add("no movement", () => { NativeSettings.SettingsPreferences.accessibility.reduceMotion = true }, () => since > 400, () => { if (!show.still) bad.push("not still"); film = []; H.flash("shot", "", "", -1, true) })
            add("there at once", () => {}, () => show.up && since > 150, () => { says("shot", "at once"); size("at once", win.middleSize); if (new Set(film.map(f => Math.round(f.w))).size > 2) bad.push("no movement, yet it grows bit by bit"); H.dismiss() })
            add("gone at once", () => {}, gone, () => rest("gone at once"))
        }
        Component.onCompleted: begin.start()
    }
    ShaderEffectSource { id: shot; x: 0; y: 300; width: stage.width + 40; height: stage.height + 8; sourceRect: Qt.rect(-20, 0, width, height); live: true; visible: !!Quickshell.env("SHOT") }
    FrameAnimation { running: true; onTriggered: probe.shoot() }
    Connections { target: win.hub.show; function onActed(k, n) { probe.did.push(k + " " + n) } }
    Timer { id: begin; interval: 3600; onTriggered: { QsSingletons.Flags.islandTime = false; probe.plan(); next.go() } }
    Timer { id: next; interval: 16; repeat: true
        property real from: 0
        function go() { console.log("AT " + probe.steps[probe.step][0]); from = Date.now(); probe.since = 0; try { probe.steps[probe.step][1]() } catch (e) { probe.bad.push(probe.steps[probe.step][0] + ": " + e) } start() }
        onTriggered: { const s = probe.steps[probe.step]; probe.since = Date.now() - from; const late = probe.since > 9000; if (!late && !s[2]()) return; stop()
            if (late) probe.bad.push(s[0] + ": did not come (" + [show.cur, show.kind, show.clock.t, show.clock.op, show.clock.l, show.leaving, show.keep, show.free, show.ready, surface.width, surface.height, win.hub.kind] + ")"); else try { s[3]() } catch (e) { probe.bad.push(s[0] + ": " + e) }
            if (++probe.step < probe.steps.length && probe.bad.length < 12) return go(); console.log("RESULT " + (probe.bad.length ? "bad " + probe.bad.join(" ;; ") : "ok") + " | " + win.middleSize.w + "x" + win.middleSize.h); Qt.quit() } }
''' + mark))
P
one() { # NAME SHAPE MIDDLE PART
    local t="$tmp/$1-$4"; mkdir -p "$t/home/.config/yemi-shell/rosa" "$t/home/.cache" "$t/state/quickshell"; mkdir -m 700 "$t/run"; cp -a "$tmp/q" "$t/q"
    echo "{\"barStyle\":\"${STYLE:-mac}\",\"schemaVersion\":1}" > "$t/state/quickshell/flags.json"; echo "{\"style\":{\"surfaceMode\":\"$2\"}}" > "$t/home/.config/yemi-shell/rosa/island.json"
    echo "PART=$4 KIND=${KIND:-} QT_QPA_PLATFORM=wayland timeout ${LIMIT:-110} quickshell -p '$t/q/shell.qml' > '$t/log' 2>&1" > "$t/go.sh"
    env -u WAYLAND_DISPLAY -u DISPLAY -u HYPRLAND_INSTANCE_SIGNATURE -u NIRI_SOCKET HOME="$t/home" XDG_CONFIG_HOME="$t/home/.config" XDG_CACHE_HOME="$t/home/.cache" XDG_STATE_HOME="$t/state" \
        ART="$tmp/art" XDG_RUNTIME_DIR="$t/run" QML_IMPORT_PATH="$plugin" SHOT="${SHOT:+$SHOT/$1}" timeout 120 setpriv --no-new-privs dbus-run-session -- kwin_wayland --virtual --width 1920 --height 1080 --no-lockscreen --no-global-shortcuts \
        --exit-with-session "bash $t/go.sh" > "$t/kwin" 2>&1
    local log; log="$(sed -E 's/\x1b\[[0-9;]*m//g' "$t/log" 2>/dev/null)"
    grep -E "IslandWindow|IslandPill|notchshow" <<<"$log" | grep -E "is not a type|ReferenceError|TypeError|Unable to assign|Binding loop|Cannot" | sort -u | head -5 | cut -c1-300 | grep . && { echo "FAIL $1 $4"; grep RESULT <<<"$log" | cut -c1-1500; return 1; }
    grep -qF "RESULT ok | $3" <<<"$log" && { echo "ok $1 $4"; return 0; }
    echo "FAIL $1 $4"; grep "AT " <<<"$log" | tail -1; grep -E "RESULT|caused by|is not a type|ERROR" <<<"$log" | tail -6 | cut -c1-2500; tail -4 <<<"$log" | cut -c1-300; tail -3 "$t/kwin" | cut -c1-300; return 1
}
grep -qF "if(show.press(point.scenePosition)){handledPress=true;return}" "$qs_root/qi/rosa/overlays/IslandWindow.qml" || { echo "a press on the island does not reach the keys"; exit 1; }
[ -n "${SHOT:-}" ] && mkdir -p "$SHOT/notch" "$SHOT/capsule"
only="${ONLY:-notch capsule}"; a= b=
for part in ${PART:-d1 d2 d3 rules}; do
    [[ $only == *notch* ]] && { one notch notch 440x97 $part & a="$a $!"; }
    [[ $only == *capsule* ]] && { one capsule island 344x78 $part & b="$b $!"; }
done
fail=0; for p in $a $b; do wait "$p" || fail=1; done
[ "$fail" = 0 ] && echo "notchshow: ok" || echo "notchshow: FAILED"
exit "$fail"
