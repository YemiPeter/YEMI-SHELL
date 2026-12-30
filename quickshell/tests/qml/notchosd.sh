#!/usr/bin/env bash
# Volume and brightness changed on the island itself: the bar at the right edge of the screen (qi/yemi/notchosd/, services/VolumeOrigin.qml,
# services/Brightness.qml), in a real Quickshell on a copy of the shell with a pretend screen (its own brightnessctl, slow, 96 steps):
#  - a finger on the island's brightness slider: the bar follows it at every step, the screen follows while it moves and ends on the last level;
#  - what the screen answers afterwards, a little rounded, never brings anything on the island, and never moves the bar back;
#  - who shows a change: the keys the island, the island's own controls the bar, everything the bar while the island is held open;
#  - the real window at the right edge: it slides in, stays while the level changes, goes after the last change, takes no press (needs kwin_wayland);
#  - the bar's drawing: the fill, the sun's rays, the moon, the speaker's waves, the cross, over 100 %, no movement.
#   bash quickshell/tests/qml/notchosd.sh     exit 0 = pass      SHOT=/folder: pictures too
set -u
here="$(cd "$(dirname "$0")" && pwd)"
qs_root="$(cd "$here/../.." && pwd)"
tmp="$(mktemp -d)"
. "$(dirname "$0")/throwaway-home.inc"
trap 'rm -rf "${tmp:?}"' EXIT
mkdir -p "$tmp/q" "$tmp/bin" "$tmp/sys/pretend"
for d in "$qs_root"/*/; do d="$(basename "$d")"; case "$d" in tests|attic) ;; *) cp -a "$qs_root/$d" "$tmp/q/$d" ;; esac; done
echo 96 > "$tmp/sys/pretend/max_brightness"; echo 48 > "$tmp/sys/pretend/brightness"
sed -i "s#/sys/class/backlight/#$tmp/sys/#g" "$tmp/q/services/Brightness.qml"
cat > "$tmp/bin/brightnessctl" <<SH2
#!/usr/bin/env bash
sleep 0.12; for a in "\$@"; do case "\$a" in *%) n=\${a%\%}; echo \$(( n * 96 / 100 )) > "$tmp/sys/pretend/brightness"; echo "\$n" >> "$tmp/asked";; esac; done
SH2
printf '#!/bin/sh\nexit 1\n' > "$tmp/bin/ddcutil"; chmod +x "$tmp/bin/"*
export PATH="$tmp/bin:$PATH"
cat > "$tmp/q/shell.qml" <<'QML'
import QtQuick
import Quickshell
import qs.qi.rosa.services
import "services" as QsServices
import "singletons" as QsSingletons
import "qi/yemi/notchosd" as O
import "qi/yemi/notchcontrols" as C
ShellRoot {
    id: t
    readonly property var origin: QsServices.VolumeOrigin
    readonly property var bright: QsServices.Brightness
    property var bad: []
    property int pulses: 0
    property int step: 0
    property var ways: []
    property real finger: 0.5
    property var levels: []
    FloatingWindow {
        implicitWidth: 960; implicitHeight: 440
        Item { id: page; anchors.fill: parent
            Image { anchors.fill: parent; fillMode: Image.PreserveAspectCrop; source: Quickshell.env("WALL") || "" }
            C.NotchDisplay { id: display; width: 640; height: 300; visible: !Quickshell.env("SHOT") }
            O.SideFace { id: face; x: 720; y: 20; still: true }
            Grid { id: sheet; visible: !!Quickshell.env("SHOT"); x: 40; y: 40; columns: 4; columnSpacing: 100; rowSpacing: 40
                Repeater { model: [["light", 1, 0], ["light", 0.55, 0], ["light", 0.2, 0], ["light", 0.01, 0], ["sink", 1, 0], ["sink", 0.45, 0], ["sink", 0.6, 1], ["source", 0.7, 0]]
                    O.SideFace { required property var modelData; tall: 170; still: true; channel: modelData[0]; value: modelData[1]; muted: !!modelData[2] } } }
        }
    }
    function find(i, n) { if (!i) return null; if (i.objectName === n) return i; for (const c of i.children || []) { const f = find(c, n); if (f) return f } return null }
    function ok(v, why) { if (!v) bad.push(why) }
    function near(a, b, e) { return Math.abs(a - b) <= (e || 0.001) }
    // as qi/RosaIntegration.qml does it
    Connections { target: t.bright; function onBrightnessChanged() { if (t.step > 0) Feedback.flash("", t.bright.brightness, true, "Brightness", false, "brightness") } }
    Connections { target: t.origin; function onSidePulseChanged() { t.levels.push(t.origin.sideValue) } }

    // a finger on the slider: 50 % down to 23 %, a movement every 16 ms, never standing still
    Timer { id: drag; interval: 16; repeat: true
        onTriggered: { t.finger -= 0.0045; display.setBri(t.finger); t.ok(t.near(t.origin.sideValue, t.finger), "the bar is behind the finger: " + t.origin.sideValue + " for " + t.finger)
            if (t.finger < 0.234) { stop(); t.ways.push("moved"); t.halfway = t.asked; after.start() } } }
    property int asked: 0
    property int halfway: 0
    Connections { target: display.light; function onAskedChanged() { t.asked++ } }
    Timer { id: after; interval: 4200; onTriggered: {
        t.ok(t.halfway >= 8, "the screen waits for the finger to stop: " + t.halfway + " times")
        t.ok(Feedback.pulse === t.pulses, "the island shows the island's own change: " + (Feedback.pulse - t.pulses) + " times")
        t.ok(t.levels.every((v, i) => i === 0 || v <= t.levels[i - 1] + 0.0001), "the bar goes back up")
        t.ok(t.near(t.bright.brightness, 0.23, 1e-6), "the level jumps afterwards: " + t.bright.brightness)
        t.ok(t.near(t.origin.sideValue, t.finger), "the bar ends at " + t.origin.sideValue)
        t.who(); t.drawn()
        // two levels in one breath, and an old answer that was still on its way
        t.bright.readBrightness(); t.bright.setBrightness(0.4); t.bright.setBrightness(0.6); last.start() } }
    Timer { id: last; interval: 90; onTriggered: { t.ok(t.bright.brightness === 0.6, "an old answer is taken for the level: " + t.bright.brightness); end.start() } }
    Timer { id: end; interval: 700; onTriggered: t.end() }

    function who() {
        let p = Feedback.pulse, s = origin.sidePulse
        const says = (why, island, side) => { ok(Feedback.pulse === p + island && origin.sidePulse === s + side, why + ": island " + (Feedback.pulse - p) + ", bar " + (origin.sidePulse - s)); p = Feedback.pulse; s = origin.sidePulse }
        const from = (v, c, off) => Feedback.flash("", v, true, "", !!off, c)
        from(0.7, "brightness"); says("the keys, brightness", 1, 0)
        from(0.62, "sink"); says("the keys, volume", 1, 0)
        origin.show("sink", 0.3, false); says("a control on the island", 0, 1); ok(origin.sideValue === 0.3 && origin.sideChannel === "sink" && !origin.sideMuted, "the bar shows " + origin.sideValue)
        from(0.29, "sink"); says("the speaker's answer", 0, 0); ok(origin.sideValue === 0.3, "the answer moves the bar")
        from(0.5, "brightness"); says("the brightness keys meanwhile", 1, 0)
        origin.show("sink", 0.3, true); says("muted on the island", 0, 1); ok(origin.sideMuted, "not muted")
        origin.told = ({}); origin.island("source"); from(0.4, "source"); says("a control that does not know the level", 0, 1)
        origin.markedAt = 0; origin.islandOpen("A", true); from(0.8, "sink"); says("the keys, the island held open", 0, 1)
        origin.islandOpen("B", true); origin.islandOpen("A", false); from(0.82, "sink"); says("still open on the other screen", 0, 1)
        origin.islandOpen("B", false); from(0.84, "sink"); says("closed again", 1, 0)
    }
    function drawn() {
        const F = n => find(face, n), fill = () => F("sideFill").height / F("sideFill").parent.height
        const set = (c, v, m) => { face.channel = c; face.value = v; face.muted = !!m }
        set("light", 1); const col = F("sideColumn"), sun = F("sideSun")
        ok(near(fill(), 1), "full: " + fill()); ok(col.height > col.width * 2.4 && col.radius > col.width * 0.3, "the column: " + col.width + "x" + col.height)
        const at = n => face.mapFromItem(F(n), 0, 0), a = at("sideMark"), b = at("sideMarkOn")
        ok(face.width === col.width && near(a.x, col.width / 2, 0.01) && a.y > col.height * 0.6 && a.y < col.height * 0.9, "the sun is not low in the bar: " + a)
        const two = why => { const c = at("sideMarkOn"); ok(near(c.x, a.x, 0.01) && near(c.y, a.y, 0.01), why + ": its two halves are apart: " + c) }; two("full")
        ok(F("sideMark").hue.hslLightness > 0.7 && F("sideMarkOn").hue.hslLightness < 0.3 && F("sideFill").clip, "it cannot be seen on both sides")
        const long = F("sideRay-0").children[0].height, core = F("sideDisc").width; ok(sun.moon === 0 && F("sideDisc").visible, "a moon by day")
        set("light", 0.3); ok(near(fill(), 0.3), "0.3: " + fill()); two("0.3"); ok(F("sideRay-0").children[0].height < long / 2 && F("sideDisc").width < core, "the sun does not shrink")
        ok(near(F("sideFill").y + F("sideFill").height, F("sideFill").parent.height, 0.01), "it does not fill from the bottom")
        set("light", 0.01); ok(sun.moon === 1 && F("sideMoon").visible && !F("sideDisc").visible && F("sideRay-3").opacity === 0, "no moon")
        set("light", 0.5); ok(sun.moon === 0 && F("sideRay-3").opacity === 1, "the moon stays")
        set("sink", 0.5); ok(!F("sideSun") && F("sideSpeaker").visible && F("sideWave-2") && !F("sideCross").visible, "no speaker")
        ok(!Qt.colorEqual(F("sideFillColor").color, QsSingletons.Look.warn), "a warning at 50 %")
        set("sink", 1.3); ok(near(fill(), 1) && Qt.colorEqual(F("sideFillColor").color, QsSingletons.Look.warn), "over 100 %")
        set("sink", 0.5, true); ok(F("sideCross").visible && F("sideWave-0").opacity === 0 && F("sideFillColor").color.hslLightness < 0.5 && F("sideMarkOn").hue.hslLightness > 0.7, "muted")
        set("sink", 0); ok(F("sideCross").visible, "nothing: no cross")
        set("source", 0.5); ok(F("sideMic").visible && !F("sideSpeaker").visible && !F("sideWave-0"), "no microphone")
    }
    function end() {
        const done = () => { console.log("RESULT NOTCHOSD " + (bad.length ? "bad " + bad.slice(0, 12).join(" ;; ") : "ok") + " | screen set " + halfway + " times while moving, bar " + levels.length); Qt.quit() }
        const d = Quickshell.env("SHOT"); if (d) { face.visible = false; page.grabToImage(r => { r.saveToFile(d + "/side.png"); done() }) } else done()
    }
    Timer { interval: 1500; running: true; onTriggered: { t.ok(t.bright.backlightDevice === "pretend" && t.near(t.bright.brightness, 0.5), "not the pretend screen"); if (t.bad.length) return t.end()
        t.step = 1; t.pulses = Feedback.pulse; drag.start() } }
}
QML
if [ -n "${SHOT:-}" ]; then
    mkdir -p "$SHOT" "$tmp/run"; chmod 700 "$tmp/run"
    echo "QT_QPA_PLATFORM=wayland timeout 40 quickshell -p '$tmp/q/shell.qml' > '$tmp/log' 2>&1" > "$tmp/go.sh"
    env -u WAYLAND_DISPLAY -u DISPLAY -u HYPRLAND_INSTANCE_SIGNATURE -u NIRI_SOCKET XDG_RUNTIME_DIR="$tmp/run" timeout 60 dbus-run-session -- kwin_wayland --virtual --width 1280 --height 720 \
        --no-lockscreen --no-global-shortcuts --exit-with-session "bash $tmp/go.sh" > /dev/null 2>&1
    log="$(cat "$tmp/log")"
else
    log="$(QT_QPA_PLATFORM=offscreen timeout 40 quickshell -p "$tmp/q/shell.qml" 2>&1)"
fi
log="$(sed -E 's/\x1b\[[0-9;]*m//g' <<<"$log")"
errors="$(grep -E 'notchosd|VolumeOrigin|Feedback.qml|Brightness.qml|NotchDisplay' <<<"$log" | grep -E 'is not a type|ReferenceError|TypeError|is not defined|unavailable|Unable to assign|Cannot assign|Binding loop' || true)"
if [ -n "$errors" ]; then printf '%s\n' "$errors"; echo "DONE bad=1 (load errors)"; exit 1; fi
if ! grep -q 'RESULT NOTCHOSD ok' <<<"$log"; then
    grep 'RESULT NOTCHOSD' <<<"$log" || tail -15 <<<"$log"
    echo "DONE bad=1"; exit 1
fi
grep -o 'RESULT NOTCHOSD.*' <<<"$log"
[ "$(tail -1 "$tmp/asked")" = 60 ] && grep -qx 23 "$tmp/asked" || { echo "the last level is lost: $(tail -4 "$tmp/asked" | tr "\n" " ")"; echo "DONE bad=1"; exit 1; }
# the window itself, on an invisible screen
if command -v kwin_wayland dbus-run-session >/dev/null; then
cat > "$tmp/q/shell.qml" <<'QML'
import QtQuick
import Quickshell
import "services" as QsServices
import "qi/yemi/notchosd" as O
ShellRoot { id: t
    property var bad: []; property real since: 0; property int moves: 0
    readonly property var win: bar.windows[0]
    O.SidePill { id: bar }
    function ok(v, why) { if (!v) bad.push(why) }
    function there() { return win.visible && win.face.opacity === 1 && Math.abs(win.width - win.face.x - win.face.width - 20) < 1 }
    // 2.4 s of changes, one every 60 ms: longer than it stays by itself
    Timer { interval: 60; repeat: true; running: true; onTriggered: { t.since += 60; const s = t.since
        if (s === 900) t.ok(!t.win.visible, "there before anything changed")
        if (s >= 1200 && s <= 3600) { t.moves++; QsServices.VolumeOrigin.show("light", 1 - (s - 1200) / 3000, false) }
        if (s === 1260) t.ok(t.win.visible && t.win.face.opacity < 1, "it does not slide in")
        if (s > 1900 && s < 3700) t.ok(t.there(), "not in its place at " + s + ": " + t.win.face.x + " " + t.win.face.opacity)
        if (s === 3660) { t.ok(Math.abs(t.win.face.level - 0.2) < 0.02, "the fill is behind: " + t.win.face.level); t.ok(t.win.anchors.right && !t.win.anchors.left && t.win.mask !== null, "not at the right edge") }
        if (s === 4800) t.ok(t.there(), "gone too soon")
        if (s === 6000) { t.ok(!t.win.visible, "it stays"); console.log("RESULT WINDOW " + (t.bad.length ? "bad " + t.bad.slice(0, 6).join(" ;; ") : "ok") + " " + t.win.width + "x" + t.win.height); Qt.quit() } } }
}
QML
mkdir -p "$tmp/run2"; chmod 700 "$tmp/run2"; echo "QT_QPA_PLATFORM=wayland timeout 30 quickshell -p '$tmp/q/shell.qml' > '$tmp/log2' 2>&1" > "$tmp/go2.sh"
env -u WAYLAND_DISPLAY -u DISPLAY -u HYPRLAND_INSTANCE_SIGNATURE -u NIRI_SOCKET XDG_RUNTIME_DIR="$tmp/run2" timeout 45 dbus-run-session -- kwin_wayland --virtual --width 1920 --height 1080 \
    --no-lockscreen --no-global-shortcuts --exit-with-session "bash $tmp/go2.sh" > /dev/null 2>&1
grep -o 'RESULT WINDOW.*' "$tmp/log2" || tail -5 "$tmp/log2"
grep -q 'RESULT WINDOW ok' "$tmp/log2" || { echo "DONE bad=1"; exit 1; }
fi
W="$qs_root/qi/rosa/overlays"
grep -qF 'on: win.hub.flashKind === "osd"' "$W/IslandWindow.qml" && ! grep -qF 'osdCard' "$W/IslandBody.qml" \
  && ! grep -qE 'islandPillSteps|id: (fill|waveMark|miniMeter)$' "$W/IslandPill.qml" && [ ! -e "$W/cards/OsdCard.qml" ] && [ ! -e "$W/IslandWave.qml" ] \
  && grep -qF "'jarvis','osd' /* YEMI-Shell: osd strip */" "$qs_root/qi/island-shelf/ActivityData.qml" \
  && grep -qF 'NotchOsd.SidePill { enabled: root.osdActive }' "$qs_root/qi/RosaIntegration.qml" \
  && ! grep -rqF 'VolumeOrigin.island(' "$qs_root/qi/yemi" \
  && grep -qF 'namespace = "yemi-side-pill"' "$qs_root/../hypr/modules/shell-layers.lua" \
  || { echo "volume displays: a patch or rule is missing (qi-yemi.py rosaosd*, level*; shell-layers.lua)"; echo "DONE bad=1"; exit 1; }
echo "DONE bad=0"
