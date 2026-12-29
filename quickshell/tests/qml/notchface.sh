#!/usr/bin/env bash
# The island's face (owner, 2026-12-28; docs/BAR.md), on rosa's real resting island in a throwaway home; nothing real is switched.
#  - all 28 expressions draw; the eyes shut before a new one; a still or hidden face never ticks, a calm one seldom;
#  - nothing on the island: the face, as wide as drawn (190); the clock or Resting look off: no face;
#  - music, Do not disturb, running hot, a call: the face reacts, nothing under it can be pressed, then today's look is back;
#  - a notification and a finished timer: it reacts once their card is closed; the bar's controls open: it looks right;
#  - a script changed in Settings is played.
# SHOT=<dir> saves pictures.
#   bash quickshell/tests/qml/notchface.sh        exit 0 = pass
set -u
here="$(cd "$(dirname "$0")" && pwd)"
qs_root="$(cd "$here/../.." && pwd)"
tmp="$(mktemp -d)"
plugin="${XDG_DATA_HOME:-$HOME/.local/share}/yemi-shell/lib/qt-6/qml"
. "$(dirname "$0")/throwaway-home.inc"
trap 'rm -rf "${tmp:?}"' EXIT
mkdir -p "$tmp/q" "$tmp/home" "$tmp/state/quickshell"
cp -a "$qs_root/." "$tmp/q/"
# this computer's own battery may be low just now, which has a face of its own: the copy does not look at it
grep -q "low: !!RestUP.UPower" "$tmp/q/qi/rosa/overlays/IslandPill.qml" || { echo "the island looks at the battery in another way now"; exit 1; }
sed -i "s/low: !!RestUP.UPower/low: false \&\& !!RestUP.UPower/" "$tmp/q/qi/rosa/overlays/IslandPill.qml"
# nor at its heat sensors: under many tests at once it really does run hot, which has a face too
echo 'echo "||"' > "$tmp/q/scripts/heat-sensors.sh"
echo '{"barStyle":"mac","schemaVersion":1,"islandRestWaiting":"off","islandRestHot":"chip","islandRestDnd":"switch"}' > "$tmp/state/quickshell/flags.json"
cat > "$tmp/q/shell.qml" <<'QML'
import QtQuick
import Quickshell
import Quickshell.Services.UPower
import qs.qi.rosa.overlays as Rosa
import qs.qi.rosa.services as RosaSvc
import qs.qi.services as Native
import "qi/yemi/notchbot" as Bot
import "qi/yemi/notchface/faces.js" as F
import "services" as Svc
import "singletons" as S
ShellRoot {
    id: root
    property var bad: []
    FloatingWindow {
        id: w; implicitWidth: 900; implicitHeight: 620; color: "#0b0c0e"
        Rectangle { id: shot; width: 900; height: 620; color: "#175a7a"
            Rectangle { id: isle; x: (900 - width) / 2; y: 12; width: Math.max(76, pill.implicitWidth + (pill.compactMedia ? 0 : 26)); height: 36; radius: 18; color: "#0b0f12"
                Rosa.IslandPill { id: pill; objectName: "pill"; anchors.centerIn: parent; height: 36; maxWidth: 400; kind: "clock" } }
            Grid { id: sheet; x: 10; y: 70; columns: 7; spacing: 6
                Repeater { model: F.FACES.concat([["left"], ["right"]])
                    Rectangle { required property var modelData; required property int index; property alias face: fv; width: 120; height: 100; radius: 18; color: "#0b0f12"
                        Bot.BotFace { id: fv; anchors.horizontalCenter: parent.horizontalCenter; y: 22; unit: 1; mood: parent.modelData[0] }
                        Text { anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 10 } color: "white"; font.pixelSize: 12; text: F.face(parent.modelData[0]).name } } } }
        }
    }
    function find(item, name) { if (!item) return null; if (item.objectName === name) return item; for (var c of item.children || []) { var x = find(c, name); if (x) return x } return null }
    readonly property var face: find(pill, "islandFace")
    function goesOn() { var l = find(pill, "facePlayer").live; return ["music", "dnd", "hot", "call"].filter(e => l[e]).join() }   // what the face is told goes on
    function seen(name) { var i = find(pill, name); return !!i && i.visible && i.opacity > 0.5 && i.parent.opacity > 0.5 }
    function on(mood, why) { if (!pill.faceUp || face.mood !== mood) bad.push(why + ": " + (pill.faceUp ? face.mood : "no face") + ", not " + mood) }
    function gone(look, why) { if (pill.faceUp || seen("islandFace")) bad.push(why + ": the face is still there"); if (look && !seen(look)) bad.push(why + ": no " + look) }
    function offKey() { for (var x = -60; x < pill.width + 60; x += 6) if (pill.hitsDndOff(pill.mapToItem(null, x, pill.height / 2))) return true; return false }
    function wide(n, why) { if (Math.abs(isle.width - n) > 1) bad.push(why + ": " + isle.width + " wide, not " + n) }
    function snap(n) { var s = Quickshell.env("SHOT"); if (s) shot.grabToImage(r => r.saveToFile(s + "/" + n + ".png")) }
    property int ticks: 0
    property real shutAt: 1                    // how far the eyes were open when the face became another one
    Connections { target: root.face; function onTChanged() { root.ticks++ } function onDrawnChanged() { root.shutAt = root.face.lids } }
    function away() { return !pill.faceUp && !seen("islandFace") }
    property var still: null
    // [how long to wait first, what then, (wait on until this is so, three seconds at most: a busy computer is late)]
    property var steps: [
        [900, () => { on("calm", "nothing goes on"); if (!seen("islandFace")) bad.push("the face is not drawn"); wide(190, "resting"); snap("faces")
                      for (var c of sheet.children) if (c.face && (c.face.parts.eyes.length !== 2 || c.face.drawn !== c.modelData[0])) bad.push("no " + c.modelData[0]); ticks = 0 }],
        [2000, () => { if (ticks < 1 || ticks > 30) bad.push("a calm face is drawn " + ticks / 2 + " times a second") }],
        // music: a script from Settings of one second, then the cover
        [10, () => { S.Flags.islandFaceScripts = { music: { steps: [["love", 1]], loop: true }, dnd: { steps: [["sleepy", 1]], loop: true }, hot: { steps: [["dizzy", 1]] }, call: { steps: [["happy", 1]] }, notification: { steps: [["star", 1]] }, timer: { steps: [["excited", 1]] } }
                     pill.songToo = true; pill.miniMedia = true }],
        [50, () => { on("love", "music starts") }],
        [400, () => { if (face.drawn !== "love" || face.lids < 1) bad.push("the new face did not open"); if (shutAt > 0.05) bad.push("the eyes do not shut before the new face: " + shutAt); if (seen("musicFace")) bad.push("the cover shows under the face"); wide(190, "music starts"); snap("face-music") }],
        [1100, () => { gone("musicFace", "music goes on"); if (goesOn() !== "music") bad.push("music goes on, the face is told " + goesOn()) }, () => away() && seen("musicFace")],
        [10, () => { pill.flashKind = "osd" }], [100, () => { gone("", "the volume") ; pill.flashKind = "" }], [300, () => { gone("musicFace", "after the volume"); pill.miniMedia = false; pill.songToo = false }],
        [300, () => { if (!pill.faceUp) bad.push("the music stopped: no face") }],
        // Do not disturb, hot, a call: pretend ones
        [10, () => RosaSvc.Dnd.preview(2)], [200, () => { on("sleepy", "Do not disturb"); if (offKey()) bad.push("Turn off can be pressed under the face") }],
        [1300, () => { gone("dndFace", "Do not disturb goes on"); if (goesOn() !== "dnd") bad.push("Do not disturb, the face is told " + goesOn()); if (!offKey()) bad.push("Turn off cannot be pressed once the face is gone"); RosaSvc.Dnd.preview(-1) }, () => away() && seen("dndFace")],
        [200, () => { Svc.Heat.preview(91) }], [200, () => on("dizzy", "running hot")], [1300, () => { gone("heatFace", "still hot"); if (goesOn() !== "hot") bad.push("hot, the face is told " + goesOn()); Svc.Heat.preview(0) }, () => away() && seen("heatFace")],
        [200, () => { Native.MicCam.preview("cam") }], [900, () => { gone("micCamFace", "the camera alone"); Native.MicCam.preview("") }],
        [1000, () => { Native.MicCam.preview("mic") }], [900, () => on("happy", "a call")], [1300, () => { gone("micCamFace", "the call goes on"); if (goesOn() !== "call") bad.push("a call, the face is told " + goesOn()); Native.MicCam.preview("") }, () => away() && seen("micCamFace")],
        // a notification: its card first
        [1000, () => { pill.flashKind = "notif"; pill.kind = "notif" }], [200, () => { if (pill.faceUp) bad.push("the face covers a notification"); pill.flashKind = ""; pill.kind = "clock" }], [150, () => on("star", "after a notification")],
        // a timer that rings (a silent stand-in: the real one makes a sound), then is stopped
        [1200, () => { on("calm", "the reaction is over"); RosaSvc.Timers.localItems = [{ id: "t9", label: "", total: 1, endsAt: 0, left: 0, running: false, ringing: true, muted: true }]; pill.flashKind = "timer" }],
        [200, () => { if (pill.faceUp) bad.push("the face covers a ringing timer"); RosaSvc.Timers.localItems = []; pill.flashKind = "" }], [150, () => on("excited", "after a timer")],
        // the bar's controls
        [1200, () => { pill.faceSide = "right" }], [300, () => { on("right", "the controls are open"); snap("face-right"); pill.faceSide = "" }],
        // the clock on the island, or nothing at all there
        [200, () => { if (face.mood === "right") bad.push("still looks right"); S.Flags.islandTime = true }], [400, () => { gone("restFace", "the clock is on the island"); S.Flags.islandTime = false; S.Flags.islandRestClock = "off" }],
        // the bot's own switch in Settings
        [400, () => { S.Flags.islandRestClock = "twotone" }], [300, () => { on("calm", "back"); S.Flags.islandBot = false }], [400, () => { gone("", "the bot switched off"); S.Flags.islandBot = true; S.Flags.islandRestClock = "off" }],
        [400, () => { gone("", "Resting look off"); S.Flags.islandRestClock = "twotone"; S.Flags.islandRestBattery = true }],
        [400, () => { if (UPower.displayDevice.isLaptopBattery) gone("restFace", "the battery is on the island"); else if (!pill.faceUp) bad.push("no battery here, and no face") }],
        // no movement
        [10, () => { S.Flags.islandRestBattery = false; pill.userIdle = true }], [500, () => { ticks = 0; if (face.t !== -1 || !pill.faceUp) bad.push("moves while nobody is there: " + face.t) }],
        [500, () => { if (ticks) bad.push("a still face ticks"); pill.userIdle = false }], [600, () => { if (!ticks) bad.push("does not move again") }]
    ]
    property int step: 0
    property int late: 0
    Timer { id: run; interval: 900; running: true; onTriggered: {
        const until = root.steps[root.step][2]; if (until && !until() && root.late++ < 30) { run.interval = 100; run.start(); return }
        root.late = 0;
        try { root.steps[root.step][1]() } catch (e) { root.bad.push("step " + root.step + ": " + e) }
        root.step++;
        if (root.step < root.steps.length) { run.interval = root.steps[root.step][0]; run.start() } else { console.log("RESULT " + (root.bad.length ? "bad " + root.bad.join(" ;; ") : "ok")); Qt.quit() }
    } }
}
QML
out="$(HOME="$tmp/home" XDG_CACHE_HOME="$tmp/cache" XDG_STATE_HOME="$tmp/state" XDG_CONFIG_HOME="$tmp/home/.config" SHOT="${SHOT:-}" \
    QML_IMPORT_PATH="$plugin" QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=rhi QSG_RHI_BACKEND=opengl QT_OPENGL=es2 timeout 60 quickshell -p "$tmp/q/shell.qml" 2>&1)"
problems="$(printf '%s\n' "$out" | grep -E "notchface|IslandPill" | grep -E "is not a type|ReferenceError|TypeError|Cannot|Unable|unavailable|Binding loop|Error:" | sort -u | head -12)"
printf '%s\n' "$out" | grep -q "RESULT ok" && [ -z "$problems" ] && { echo "notchface: ok"; exit 0; }
printf '%s\n' "$out" | grep -E "RESULT|caused by|is not a type|ERROR" | tail -8 | cut -c1-1800; printf '%s\n' "$problems"
echo "notchface: FAILED"; exit 1
