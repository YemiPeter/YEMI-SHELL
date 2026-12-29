#!/usr/bin/env bash
# The light round the closed island's edge, and who changed the volume or brightness (owner, 2026-12-29; docs/ISLAND-PILL.md; qi/yemi/notchlining,
# qi/yemi/notchosd): the real island window (Island.qml, IslandWindow.qml) in the Mac style, in a throwaway home, on an invisible screen of its own,
# the notch and the capsule at the same time. Nothing of this computer is touched: pretend messages, pretend levels (Feedback.flash), stand-in lights.
#  - after a message, a wallpaper, the battery and music the light runs once, only when the island is back in its own shape; the outline stands still;
#  - not after the volume, caps lock or a workspace; one lap for two messages; a new message ends it; none without movement;
#  - a level from the keys or the bar's controls: the island shows it, not the side bar; from the island's own cards: the side bar at the right, not the island.
# SHOT=<dir> saves pictures; ONLY=notch runs one of the two. Without KWin the test is skipped.
#   bash quickshell/tests/qml/notchlining.sh        exit 0 = pass
set -u
command -v kwin_wayland dbus-run-session >/dev/null || { echo "SKIP notchlining (no kwin_wayland)"; exit 0; }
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
import "qi/yemi/notchosd" as Osd
ShellRoot { Rosa.Island {} Osd.SidePill {} }
QML
} > "$tmp/q/shell.qml"
python3 -I - "$tmp/q/qi/rosa/overlays/IslandWindow.qml" <<'P'
import sys
p = sys.argv[1]; s = open(p).read(); mark = '    MorphSpring {\n        id: morph\n'; assert s.count(mark) == 1
s = s.replace('\nPanelWindow {', '\nimport "../../yemi/notchosd/notchosd.js" as Osd2\nimport "../../yemi/notchcontrols" as Controls2\nimport "../../yemi/notchsound" as Sound2\nimport "../../yemi/barpanel" as Panel2\nPanelWindow {', 1)
s = s.replace('            IslandRim {\n', '            IslandRim {\n                id: edge\n', 1); assert 'id: edge' in s
q = p.replace('rosa/overlays/IslandWindow.qml', 'yemi/notchsound/NotchSound.qml'); t = open(q).read(); assert 'readonly property var deviceAudio' in t; open(q, 'w').write(t.replace('readonly property var deviceAudio', 'property var deviceAudio'))
open(p, 'w').write(s.replace(mark, '''    // the test, inside the window so that it can see everything
    QtObject { id: probe
        property var bad: []; property int step: 0; property var steps: []; property real since: 0; property var film: []; property string ways: ""
        function find(i, n) { if (!i || !i.visible) return null; if (i.objectName === n) return i; for (const c of i.children || []) { const x = find(c, n); if (x) return x } return null }
        function snap(n) { const d = Quickshell.env("SHOT"); if (d) (shot.sourceItem = stage, shot).grabToImage(r => r.saveToFile(d + "/" + n + ".png")) }
        function shoot() { const a = surface.mapToItem(null, 0, 0); film.push({ x: a.x, y: a.y, w: surface.width, h: surface.height, r: surface.corner, on: lining.on, light: edge.shimmer && edge.visible }) }
        function lit(why) { const z = win.closedSize, on = film.filter(f => f.on); if (on.length < 20) return bad.push(why + ": the light ran on " + on.length + " frames")
            for (const f of on) if (!f.light || Math.abs(f.w - z.w) > 0.6 || Math.abs(f.h - z.h) > 0.6 || Math.abs(f.x - on[0].x) > 0.6 || Math.abs(f.y - on[0].y) > 0.1) { bad.push(why + ": not on the still island: " + JSON.stringify(f)); break }
            if (lining.laps !== was + 1) bad.push(why + ": " + (lining.laps - was) + " laps") }
        function dark(why) { if (lining.laps !== was || lining.on || lining.due) bad.push(why + ": the light ran") }
        property int was: 0; property int pulses: 0; property int sides: 0
        function mark() { film = []; was = lining.laps; pulses = Feedback.pulse; sides = QsSvc.VolumeOrigin.sidePulse }
        function add(n, go, until, check) { steps.push([n, go, until, check || (() => {})]) }
        function over() { return since > 700 && !lining.on && !lining.due && lining.laps > was } function calm() { return since > 1100 && win.hub.flashKind === "" }
        function level(ch, v) { Feedback.flash("x", v, true, Math.round(v * 100) + "%", false, ch) }
        function plan() {
            add("at rest", () => mark(), () => since > 900, () => { dark("at rest") })
            add("a message", () => { mark(); win.hub.flash("done", "", "Copied everything", -1, true) }, () => since > 500, () => { if (lining.on) bad.push("the light runs under the message"); win.hub.dismiss() })
            add("then the light", () => {}, () => lining.on, () => {})
            add("half way", () => {}, () => since > 1300, () => snap("light"))
            add("once", () => {}, over, () => { lit("after a message") })
            add("a notification", () => { mark(); win.hub.arrive({ app: "Telegram", summary: "Ada", body: "Are you there?", image: "", icon: "", critical: false, live: null }) }, () => win.hub.flashKind === "notif" && since > 900, () => { if (lining.on) bad.push("the light runs under the notification"); win.hub.dismiss() })
            add("the notification over", () => {}, over, () => lit("after a notification"))
            add("a wallpaper", () => { mark(); IslandBus.wallApplied("/pretend.jpg", "#74d5fc") }, () => since > 400, () => { win.hub.wallFinish() })
            add("the wallpaper over", () => { win.hub.dismiss() }, over, () => lit("after a wallpaper"))
            add("the battery", () => { mark(); QsSvc.PowerAlerts.fake(18, 0) }, () => flip.t > 1.2, () => { if (lining.on) bad.push("the light runs under the battery"); win.hub.dismiss() })
            add("the battery over", () => {}, over, () => { lit("after the battery"); QsSvc.PowerAlerts.fake(64, 1); win.hub.dismiss(); flip.end() })
            add("calm again", () => {}, () => since > 4200 && !lining.on && !lining.due, () => {})
            add("two messages", () => { mark(); win.hub.flash("done", "", "One", -1, true) }, () => since > 400, () => { win.hub.flash("fail", "", "Two", -1, true) })
            add("both over", () => {}, () => since > 400, () => { win.hub.dismiss() })
            add("one lap", () => {}, over, () => lit("two messages"))
            add("cut short", () => { mark(); win.hub.flash("done", "", "One", -1, true); win.hub.dismiss() }, () => lining.on && since > 600, () => { win.hub.flash("keys", "", "US", -1, true) })
            add("a new message ends it", () => {}, () => since > 200, () => { if (lining.on) bad.push("the light stays under a new message"); win.hub.dismiss() })
            add("keys do not light it", () => {}, () => since > 1200, () => { if (lining.on || lining.laps !== was + 1) bad.push("the keyboard layout lit it") })
            add("a workspace", () => { mark(); win.hub.deskTurned("1", "2", 1) }, () => desk.up, () => {})
            add("no light", () => {}, () => !desk.up && since > 700, () => dark("a workspace"))
            for (const ch of ["sink", "light"]) {
                add(ch + " from the keys", () => { mark(); level(ch, 0.4); level(ch, 0.5) }, () => since > 500, () => { if (win.hub.flashKind !== "osd") bad.push(ch + " from the keys: the island shows " + win.hub.flashKind); if (QsSvc.VolumeOrigin.sidePulse !== sides) bad.push(ch + " from the keys: the side bar"); const S = find(pill, "islandPillSteps"); if (!S || S.opacity < 0.9 || S.parent.clip || S.mapToItem(surface, 0, 0).x < 4 || S.mapToItem(surface, S.width, 0).x > surface.width - 4) bad.push(ch + " from the keys: the strip is cut"); snap("keys-" + ch); win.hub.dismiss() })
                add(ch + " keys over", () => {}, calm, () => dark(ch + " from the keys"))
            }
            // the island's own cards, on stand-ins, and the bar's controls
            const V = QsSvc.VolumeOrigin; const own = (why, ch, go) => {
                add(why, () => { V.markedAt = 0; mark(); go() }, () => since > 150, () => { level(ch, 0.6) })
                add(why + " shown", () => {}, () => since > 400, () => { if (V.sidePulse !== sides + 1 || Osd2.kindOf(V.sideChannel) !== Osd2.kindOf(ch) || V.sideValue !== 0.6) bad.push(why + ": no side bar"); if (win.hub.flashKind === "osd") bad.push(why + ": the island too") }) }
            own("the Display card", "light", () => display.setBri(0.6)); own("the Volume card", "sink", () => volume.setVol(0.6)); own("its mute", "sink", () => volume.toggleMute()); own("its microphone", "source", () => volume.setMic(0.6))
            own("Sound sources", "sink", () => { sound.mics = false; sound.setDevice(0.6) }); own("its other mute", "sink", () => sound.muteDevice()); own("its microphones", "source", () => { sound.mics = true; sound.setDevice(0.6) })
            const bar = (why, ch, go) => {
                add(why, () => { V.markedAt = 0; mark(); go() }, () => since > 150, () => { level(ch, 0.7) })
                add(why + " shown", () => {}, () => since > 400, () => { if (V.sidePulse !== sides) bad.push(why + ": the side bar"); if (win.hub.flashKind !== "osd") bad.push(why + ": not on the island"); win.hub.dismiss() }) }
            bar("the bar's brightness", "light", () => barModel.setBrightness(0.7)); bar("the bar's volume", "sink", () => barModel.setVolume(0.7)); bar("the bar's sound", "sink", () => barModel.setSound(false))
            add("without movement", () => { NativeSettings.SettingsPreferences.accessibility.reduceMotion = true }, () => since > 900, () => { mark(); win.hub.flash("done", "", "Still", -1, true); win.hub.dismiss() })
            add("no light at all", () => {}, () => since > 1200, () => dark("without movement"))
        }
        Component.onCompleted: begin.start()
    }
    component Level: QtObject { property real volume: 0.3; property bool muted: false }
    QtObject { id: lamp; property real brightness: 0.3; property bool backlightAvailable: true; function setBrightness(v) { brightness = v } }
    Item { visible: false
        Controls2.NotchDisplay { id: display; light: lamp; night: null; width: 640; height: 200 }
        Controls2.NotchVolume { id: volume; outAudio: Level {} micAudio: Level {} width: 640; height: 200 }
        Sound2.NotchSound { id: sound; deviceAudio: Level {} width: 640; height: 200 }
        Panel2.BarModel { id: barModel; light: lamp; sound: ({ out: { audio: loud }, nodes: [], pick: () => {} }) }
        Level { id: loud }
    }
    ShaderEffectSource { id: shot; x: 0; y: 300; width: stage.width + 40; height: stage.height + 8; sourceRect: Qt.rect(-20, 0, width, height); live: true; visible: !!Quickshell.env("SHOT") }
    FrameAnimation { running: true; onTriggered: probe.shoot() }
    Timer { id: begin; interval: 3600; onTriggered: { const f = QsSingletons.Flags; f.islandTime = false; probe.plan(); next.go() } }
    Timer { id: next; interval: 16; repeat: true
        property real from: 0
        function go() { console.log("AT " + probe.steps[probe.step][0]); from = Date.now(); probe.since = 0; try { probe.steps[probe.step][1]() } catch (e) { probe.bad.push(probe.steps[probe.step][0] + ": " + e) } start() }
        onTriggered: { const s = probe.steps[probe.step]; probe.since = Date.now() - from; const late = probe.since > 7000; if (!late && !s[2]()) return; stop()
            if (late) probe.bad.push(s[0] + ": did not come (rest " + lining.rest + ", due " + lining.due + ", on " + lining.on + ", " + win.hub.kind + " " + win.hub.flashKind + ")"); else try { s[3]() } catch (e) { probe.bad.push(s[0] + ": " + e) }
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
    grep -E "IslandWindow|IslandPill|notchlining|notchosd|notchcontrols|notchsound|BarModel" <<<"$log" | grep -E "is not a type|ReferenceError|TypeError|Unable to assign|Binding loop|Cannot" | sort -u | head -5 | cut -c1-300 | grep . && { echo "FAIL $1 $4"; grep RESULT <<<"$log" | cut -c1-1500; return 1; }
    grep -qF "RESULT ok | " <<<"$log" && { echo "ok $1 $4"; return 0; }
    echo "FAIL $1 $4"; grep "AT " <<<"$log" | tail -1; grep -E "RESULT|caused by|is not a type|ERROR" <<<"$log" | tail -6 | cut -c1-2500; tail -4 <<<"$log" | cut -c1-300; tail -3 "$t/kwin" | cut -c1-300; return 1
}
[ -n "${SHOT:-}" ] && mkdir -p "$SHOT/notch" "$SHOT/capsule"
only="${ONLY:-notch capsule}"; a= b=
for part in rules; do
    [[ $only == *notch* ]] && { one notch notch 440x97 $part & a="$a $!"; }
    [[ $only == *capsule* ]] && { one capsule island 344x78 $part & b="$b $!"; }
done
fail=0; for p in $a $b; do wait "$p" || fail=1; done
[ "$fail" = 0 ] && echo "notchlining: ok" || echo "notchlining: FAILED"
exit "$fail"
