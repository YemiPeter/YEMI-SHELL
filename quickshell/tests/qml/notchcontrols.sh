#!/usr/bin/env bash
# The island's Display, Volume and Power cards (qi/yemi/notchcontrols; owner, 2026-12-26): all load against the real
# shell with stand-ins for the screen, Night light and the sound (so nothing real changes); C is the default
# look of each (horizon, wave), then A (dial) and B (faders) through the settings (a throwaway state folder).
# Taps and drags move the stand-ins: a quick level, the Night light key and warmth, mute, the volume and mic,
# the outputs; Power: Lock on a tap, Restart let go early does nothing, Shut down held to the end runs (a
# stand-in session that only writes down the key: nothing real ever runs), the power mode. Checks rosa's page 13 is these cards (patch rosacontrols). SHOT=<dir> saves each look.
#   bash quickshell/tests/qml/notchcontrols.sh        exit 0 = pass
set -u
here="$(cd "$(dirname "$0")" && pwd)"
qs_root="$(cd "$here/../.." && pwd)"
tmp="$(mktemp -d)"
. "$(dirname "$0")/throwaway-home.inc"
trap 'rm -rf "${tmp:?}"' EXIT
cp -a "$qs_root/." "$tmp/"
mkdir -p "$tmp/state"
cat > "$tmp/shell.qml" <<'QML'
import QtQuick
import Quickshell
import "singletons" as QsS
import "qi/yemi/notchcontrols" as NCx
import "qi/yemi/notchcontrols/notchcontrols.js" as N
ShellRoot {
    id: root
    QtObject { id: light; property real brightness: 0.62; property int sets: 0; function setBrightness(v) { brightness = v; sets++ } }
    QtObject { id: night; property bool enabled: false; property int temperature: 4500
               function toggle() { enabled = !enabled } function setTemperature(k) { temperature = k } }
    QtObject { id: outA; property real volume: 0.48; property bool muted: false }
    QtObject { id: micA; property real volume: 0.7; property bool muted: false }
    QtObject { id: spk; objectName: "fakeDevice"; property string name: "alsa_output.pci.analog-stereo"; property string description: "Speakers" }
    QtObject { id: buds; objectName: "fakeDevice"; property string name: "bluez_output.buds"; property string description: "Buds Pro" }
    QtObject { id: hdmi; objectName: "fakeDevice"; property string name: "alsa_output.hdmi-stereo"; property string description: "HDMI" }
    QtObject { id: a1; property real volume: 0.72; property bool muted: false }
    QtObject { id: a2; property real volume: 0.4; property bool muted: false }
    property var picked: null
    property var ran: []
    QtObject { id: sess; function run(k) { root.ran = root.ran.concat([k]) } }
    QtObject { id: pwr; property bool canHibernate: true; property string mode: "balanced"; property bool hasPerformance: true; property int pct: 78; property bool plugged: false
               property real toEmpty: 12000; property real toFull: 0; function setMode(k) { mode = k } }
    FloatingWindow {
        implicitWidth: 800; implicitHeight: 300; color: "#17181b"
        Rectangle { id: shot; width: 800; height: 300; color: "#17181b"; radius: 30
            NCx.NotchDisplay { id: disp; x: 22; y: 22; width: 756; height: 256; light: light; night: night; visible: root.kind === "display" }
            NCx.NotchVolume { id: vol; x: 22; y: 22; width: 756; height: 256; visible: root.kind === "volume"
                out: spk; mic: null; outAudio: outA; micAudio: micA; devices: [spk, buds, hdmi]
                apps: [{ name: "Spotify", nodes: [{ audio: a1 }] }, { name: "Firefox", nodes: [{ audio: a2 }] }]
                pickFn: n => root.picked = n }
            NCx.PowerCard { id: pc; x: 22; y: 22; width: 756; height: 256; visible: root.kind === "power"; session: sess; power: pwr } }
    }
    property string kind: "display"
    function find(item, name) {
        if (!item) return null;
        if (item.objectName === name) return item;
        var kids = (item.children || []);
        if (item.contentItem) kids = kids.concat([item.contentItem]);
        for (var i = 0; i < kids.length; i++) { var x = find(kids[i], name); if (x) return x; }
        return null;
    }
    function tap(item) { var h = null; for (var i = 0; i < item.data.length; i++) if (String(item.data[i]).indexOf("TapHandler") >= 0) h = item.data[i]; if (h) h.tapped(null, Qt.LeftButton); return !!h }
    function snap(name) { var d = Quickshell.env("SHOT"); if (d) shot.grabToImage(r => r.saveToFile(d + "/" + name + ".png")); }
    property var bad: []
    property int step: 0
    property var steps: [
        () => { QsS.Flags.islandDisplayLook = ""; QsS.Flags.islandVolumeLook = "" },
        () => {},
        () => {
            if (!find(disp, "displayLook-horizon")) bad.push("horizon is not the Display default");
            if (find(disp, "displayPct").text !== "62%") bad.push("display % " + find(disp, "displayPct").text);
            find(disp, "displayStrip").moved(0.3);
        },
        () => {},
        () => {
            if (Math.abs(light.brightness - 0.3) > 0.001 || light.sets !== 1) bad.push("strip did not set the screen once: " + light.brightness + " x" + light.sets);
            find(disp, "displayNightKey").pressed();
            if (!night.enabled) bad.push("Night light key did not turn it on");
            find(disp, "displayWarmth").moved(1);
        },
        () => {},
        () => {
            if (night.temperature !== 2500) bad.push("warmth did not reach 2500 K: " + night.temperature);
            light.brightness = 0.62; light.sets = 0;
        },
        () => snap("display-horizon"),
        () => { QsS.Flags.islandDisplayLook = "dial" },
        () => {
            if (!find(disp, "displayLook-dial") || !find(disp, "displayDial")) bad.push("dial did not load");
            find(disp, "dialUp").pressed();
        },
        () => {},
        () => { if (Math.abs(light.brightness - 0.65) > 0.001) bad.push("dial + did not step to 65%: " + light.brightness);
                var p = find(disp, "displayPreset-reading"); if (!p || !tap(p)) bad.push("no Reading preset") },
        () => {},
        () => { if (Math.abs(light.brightness - 0.45) > 0.001) bad.push("Reading did not set 45%: " + light.brightness); light.brightness = 0.62 },
        () => snap("display-dial"),
        () => { QsS.Flags.islandDisplayLook = "faders" },
        () => { if (!find(disp, "displayLook-faders") || !find(disp, "displayFader")) bad.push("faders did not load");
                var t = find(disp, "displayNightTile"); if (!t || !tap(t)) bad.push("no Night light tile") },
        () => { if (night.enabled) bad.push("Night light tile did not turn it off"); night.enabled = true; night.temperature = 3400 },
        () => snap("display-faders"),
        // ---- Volume ----
        () => { root.kind = "volume" },
        () => {
            if (!find(vol, "volumeLook-wave")) bad.push("wave is not the Volume default");
            if (find(vol, "volumePct").text !== "48%") bad.push("volume % " + find(vol, "volumePct").text);
            find(vol, "volumeStrip").moved(0.8);
            if (Math.abs(outA.volume - 0.8) > 0.001) bad.push("volume strip " + outA.volume);
            find(vol, "volumeMic").moved(0.25);
            if (Math.abs(micA.volume - 0.25) > 0.001) bad.push("mic strip " + micA.volume);
            find(vol, "volumeMute").pressed();
            if (!outA.muted) bad.push("mute key did not mute");
            if (find(vol, "volumePct").text !== "Muted") bad.push("muted shows " + find(vol, "volumePct").text);
            find(vol, "volumeMute").pressed();
            outA.volume = 0.48; micA.volume = 0.7;
        },
        () => snap("volume-wave"),
        () => { QsS.Flags.islandVolumeLook = "dial" },
        () => { if (!find(vol, "volumeLook-dial") || !find(vol, "volumeDial")) bad.push("volume dial did not load");
                if (!find(vol, "volumeApp-Spotify")) bad.push("no Spotify line");
                var d = find(vol, "volumeDevice-Buds Pro"); if (!d || !tap(d)) bad.push("no Buds pill") },
        () => { if (root.picked !== buds) bad.push("tapping Buds did not pick it") },
        () => snap("volume-dial"),
        () => { QsS.Flags.islandVolumeLook = "faders" },
        () => { if (!find(vol, "volumeLook-faders") || !find(vol, "volumeTile-2")) bad.push("volume faders did not load");
                find(vol, "volumeFader").moved(0.3); if (Math.abs(outA.volume - 0.3) > 0.001) bad.push("volume fader " + outA.volume); outA.volume = 0.48 },
        () => snap("volume-faders"),
        // ---- Power (look B, tiles) ----
        () => { root.kind = "power" },
        () => {
            for (const k of ["lock", "sleep", "hibernate", "restart", "shutdown"]) if (!find(pc, "powerTile-" + k)) bad.push("no " + k + " tile");
            if (find(pc, "powerPct").text !== "78%") bad.push("battery " + find(pc, "powerPct").text);
            if (find(pc, "powerBatteryLine").text !== "3 h 20 left") bad.push("battery line " + find(pc, "powerBatteryLine").text);
            var h = find(pc, "powerHold-lock"); h.pressed = true; h.pressed = false;
            if (JSON.stringify(root.ran) !== '["lock"]') bad.push("Lock did not fire on a tap: " + root.ran);
            find(pc, "powerHold-restart").pressed = true;
        },
        () => { find(pc, "powerHold-restart").pressed = false; },
        () => { if (root.ran.indexOf("restart") >= 0) bad.push("Restart ran without a full hold");
                if (find(pc, "powerHold-restart").progress > 0.05) bad.push("the ring did not empty after letting go");
                find(pc, "powerHold-shutdown").pressed = true },
        () => { if (find(pc, "powerHold-shutdown").progress <= 0.2) bad.push("the shut down ring is not filling");
                var lq = find(pc, "powerLiquid-shutdown"); if (!lq || lq.level <= 0.2 || !lq.moving) bad.push("the Shut down liquid is not rising");
                find(pc, "powerTile-lock").splash(); snap("power") },
        () => {},
        () => { if (root.ran.indexOf("shutdown") < 0) bad.push("a full hold did not shut down (stand-in): " + root.ran);
                find(pc, "powerHold-shutdown").pressed = false;
                var m = find(pc, "powerMode-saver"); if (!m || !tap(m)) bad.push("no saver row") },
        () => { if (pwr.mode !== "saver") bad.push("saver row did not set the mode: " + pwr.mode);
                pwr.hasPerformance = false },
        () => { if (find(pc, "powerMode-performance")) bad.push("Performance offered on a machine without it") },
        () => { find(pc, "powerHold-logout").pressed = true },
        () => { var f = find(pc, "powerLogoutFill"); if (!f || f.level <= 0.2 || !f.moving) bad.push("the Log out liquid does not pour while held"); snap("power-logout") },
        () => { find(pc, "powerHold-logout").pressed = false;
                if (root.ran.indexOf("logout") < 0) bad.push("a full hold on Log out did not run it (stand-in): " + root.ran) },
        () => { console.log("RESULT NOTCHCONTROLS " + (bad.length ? bad.join("; ") : "ok")); Qt.quit() }
    ]
    Timer { interval: 700; running: true; repeat: true; onTriggered: { var s = root.step++; if (s < root.steps.length) root.steps[s]() } }
}
QML
log="$(cd "$tmp" && XDG_STATE_HOME="$tmp/state" QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=rhi QSG_RHI_BACKEND=opengl QT_OPENGL=es2 timeout 90 quickshell -p "$tmp/shell.qml" 2>&1 | sed -E 's/\x1b\[[0-9;]*m//g')"
errors="$(printf '%s\n' "$log" | grep -E 'notchcontrols/' | grep -E 'is not a type|ReferenceError|TypeError|is not defined|unavailable|Unable to assign|Cannot assign|Cannot read|non-existent' || true)"
fail=0
if [ -n "$errors" ]; then printf 'errors:\n%s\n' "$errors" | head; fail=1; fi
if ! printf '%s\n' "$log" | grep -q 'RESULT NOTCHCONTROLS ok'; then
    printf '%s\n' "$log" | grep 'RESULT NOTCHCONTROLS' || printf '%s\n' "$log" | tail -25
    fail=1
fi
d="$qs_root/qi/rosa/overlays/IslandDashboard.qml"
grep -qF 'YEMI-Shell: Display and Volume cards' "$d" && grep -qF 'onViewRequested: (page, view) => panel.notchGo(page, view)' "$d" && grep -qF 'PowerCard' "$qs_root/qi/yemi/notchcontrols/NotchControls.qml" && grep -qF 'if(page===13)panel.controlsKind=view' "$d" \
  && [ "$(grep -o '13:800' "$d" | wc -l)" = 2 ] && [ "$(grep -o '13:300' "$d" | wc -l)" = 2 ] \
  && grep -qE '\|\| panel\.page===8 \|\| panel\.page===1( \|\| panel\.page===[0-9]+)* \|\| panel\.page===13[ )]' "$d" \
  || { echo "rosa is not patched for the Display and Volume cards (run qi/tools/qi-yemi.py)"; fail=1; }
[ "$fail" = 0 ] && echo "PASS notchcontrols" || { echo "FAIL notchcontrols"; exit 1; }
