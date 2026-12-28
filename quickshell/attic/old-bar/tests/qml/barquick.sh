#!/usr/bin/env bash
# The bar's quick controls (owner, 2026-12-28; qi/yemi/barquick, Flags.barQuick), with stand-ins only:
#  - a click on the button asks for the panel, and the Settings switch hides the button;
#  - the switches turn Wi-Fi and Bluetooth on and off and say what is connected;
#  - the sliders set brightness and volume, end on the last value, and moving the volume unmutes;
#  - its changes are quiet: neither the island nor the side pill shows them, while the island's own still do.
# Throwaway home. SHOT=<dir> saves pictures.
#   bash quickshell/tests/qml/barquick.sh        exit 0 = pass
set -u
here="$(cd "$(dirname "$0")" && pwd)"
qs_root="$(cd "$here/../.." && pwd)"
tmp="$(mktemp -d)"
plugin="${XDG_DATA_HOME:-$HOME/.local/share}/yemi-shell/lib/qt-6/qml"
trap 'rm -rf "${tmp:?}"' EXIT
mkdir -p "$tmp/q" "$tmp/home" "$tmp/state/quickshell" "$tmp/bin"
cp -a "$qs_root/." "$tmp/q/"
printf 'import QtQuick\nItem { property var hostWindow; property real maxWidth }\n' > "$tmp/q/qi/ui/topbar/statusarea/systemtray/SystemTray.qml"
printf 'import QtQuick\nItem { }\n' > "$tmp/q/qi/ui/topbar/statusarea/systemtray/BTDeviceTray.qml"
printf 'import QtQuick\nItem { property var hostWindow }\n' > "$tmp/q/qi/ui/topbar/statusarea/ScreenSharingIndicator.qml"
for c in brightnessctl nmcli bluetoothctl wpctl pactl rfkill; do
    printf '#!/bin/sh\necho "%s $*" >> "%s/calls"\n' "$c" "$tmp" > "$tmp/bin/$c"; chmod +x "$tmp/bin/$c"
done
echo '{"barStyle":"quickintosh","schemaVersion":1}' > "$tmp/state/quickshell/flags.json"
cat > "$tmp/q/shell.qml" <<'QML'
import QtQuick
import QtTest
import Quickshell
import qs.qi.ui.topbar.statusarea
import qs.qi.services
import "qi/yemi/barquick"
import "qi/yemi/settingspages" as SP
import "services" as Svc
import "singletons" as S
ShellRoot {
    id: root
    property var bad: []
    property int asked: 0
    property int askedX: 0
    QtObject { id: net; property bool wifiEnabled: true; property var active: ({ ssid: "Test network" }); function enableWifi(on) { wifiEnabled = on; if (!on) active = null } }
    QtObject { id: bt; property bool enabled: false }
    QtObject { id: light; property bool backlightAvailable: true; property real brightness: 0.4; property var sets: []; function setBrightness(v) { sets = sets.concat([v]); brightness = v } }
    QtObject { id: audio; property real volume: 0.3; property bool muted: true }
    FloatingWindow {
        id: w; implicitWidth: 900; implicitHeight: 560; color: "#0b0c0e"
        Rectangle { id: shot; width: 900; height: 560; color: "#175a7a"
            StatusArea { id: bar; x: 200; y: 4; hostWindow: w; barWidth: 900; onToggleQuick: x => { root.asked++; root.askedX = x } }
            BarQuickPanel { id: panel; x: 540; y: 44; width: 320; height: implicitHeight; opened: true; net: net; adapter: bt; light: light; out: null; outAudio: audio
                            devices: [{ connected: true, name: "Test buds" }, { connected: false, name: "Old mouse" }] }
            SP.BarButtonsCard { id: buttons; x: 20; y: 44; width: 486 } }
        TestCase { id: tc; when: false }
    }
    function find(item, name) { if (!item) return null; if (item.objectName === name) return item; for (var c of item.children || []) { var x = find(c, name); if (x) return x } return null }
    function words(item) { if (!item || !item.visible) return ""; var t = item.text !== undefined ? item.text + "|" : ""; for (var c of item.children || []) t += words(c); return t }
    function has(t) { if (words(panel).indexOf(t) < 0) bad.push("no '" + t + "' in " + words(panel)) }
    function drag(name, to) { var t = find(find(panel, name), "sliderTrack"); tc.mouseClick(t, t.width * to, t.height / 2) }
    function snap(n) { var s = Quickshell.env("SHOT"); if (s) shot.grabToImage(r => r.saveToFile(s + "/" + n + ".png")) }
    property var steps: [
        () => {}, () => {},
        () => { var b = find(bar, "menubar-target-quickOpened"); if (!b || !b.visible) bad.push("no button"); else tc.mouseClick(b)
                if (asked !== 1 || askedX < 200) bad.push("click asked " + asked + " at " + askedX)
                has("Test network"); has("Off"); has("40 %"); has("Volume · muted|0 %") },
        () => { tc.mouseClick(find(panel, "switch-Bluetooth")); tc.mouseClick(find(panel, "switch-Wi-Fi")) },
        () => { if (!bt.enabled || net.wifiEnabled) bad.push("switches: bt " + bt.enabled + " wifi " + net.wifiEnabled); has("Test buds"); has("Off"); if (words(panel).indexOf("Old mouse") >= 0) bad.push("lists a device that is not connected") },
        () => { tc.mouseClick(find(panel, "switch-Wi-Fi")) },
        () => { if (!net.wifiEnabled) bad.push("Wi-Fi did not come back"); has("Not connected"); drag("quickVolume", 0.5) },
        () => { if (Math.abs(audio.volume - 0.5) > 0.02 || audio.muted) bad.push("volume " + audio.volume + " muted " + audio.muted)
                drag("quickBrightness", 0.2); drag("quickBrightness", 0.6); drag("quickBrightness", 0.8) },
        () => { var last = light.sets[light.sets.length - 1]; if (!light.sets.length || Math.abs(last - 0.81) > 0.02 || light.sets.length > 2) bad.push("brightness " + JSON.stringify(light.sets)); snap("panel")
                drag("quickBrightness", 0) },
        () => { if (light.brightness < 0.05) bad.push("the screen can go black: " + light.brightness)
                var p = Svc.VolumeOrigin.sidePulse; Svc.VolumeOrigin.panel("sink")
                if (!Svc.VolumeOrigin.fromIsland("sink")) bad.push("the island would show the change"); Svc.VolumeOrigin.side("sink", 0.5, false)
                if (Svc.VolumeOrigin.sidePulse !== p) bad.push("the side pill shows the change")
                Svc.VolumeOrigin.island("sink"); Svc.VolumeOrigin.side("sink", 0.5, false); if (Svc.VolumeOrigin.sidePulse !== p + 1) bad.push("the island's own side pill is gone") },
        () => { drag("quickVolume", 0.4); if (!Svc.VolumeOrigin.markedQuiet) bad.push("a volume change is not marked quiet"); Svc.VolumeOrigin.island("light"); drag("quickBrightness", 0.5) },
        () => { if (!Svc.VolumeOrigin.markedQuiet || Svc.VolumeOrigin.markedChannel !== "light") bad.push("a brightness change is not marked quiet"); tc.mouseClick(find(buttons, "switch-Quick controls")) },
        () => { if (S.Flags.barQuick || find(bar, "menubar-target-quickOpened").visible) bad.push("the Settings switch does not hide the button") }
    ]
    property int step: 0
    Timer { interval: 350; repeat: true; running: true; onTriggered: {
        if (root.step < root.steps.length) { try { root.steps[root.step]() } catch (e) { root.bad.push("step " + root.step + ": " + e) } root.step++ }
        else { console.log(root.bad.length ? "BARQUICK FAIL " + root.bad.join(" ; ") : "BARQUICK PASS"); Qt.quit() } } }
}
QML
out="$(PATH="$tmp/bin:$PATH" HOME="$tmp/home" XDG_CONFIG_HOME="$tmp/home/.config" XDG_STATE_HOME="$tmp/state" XDG_CACHE_HOME="$tmp/cache" \
    QML_IMPORT_PATH="$plugin" QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=rhi QSG_RHI_BACKEND=opengl QT_OPENGL=es2 \
    timeout 60 quickshell -p "$tmp/q/shell.qml" 2>&1)"
fail=0
printf '%s\n' "$out" | grep -E "BARQUICK|yemi/barquick.*(Error|Cannot|not a type)|Failed to load|caused by" | cut -c1-900
printf '%s\n' "$out" | grep -q "BARQUICK PASS" || fail=1
# the panel's window and its closing with the other menus
r="$qs_root/qi/yemi/QuickintoshRoot.qml"
[ "$(grep -c 'quickOpened *= *false' "$r")" -ge 4 ] && grep -q 'BarQuickPanel {' "$r" && grep -q 'onToggleQuick' "$r" && grep -q 'onToggleQuick' "$qs_root/qi/ui/topbar/TopBar.qml" \
    || { echo "the panel is not wired to the bar"; fail=1; }
[ "$fail" = 0 ] && echo "barquick: ok"
exit "$fail"
