#!/usr/bin/env bash
# The bar's controls panel (owner, 2026-12-28; docs/BAR.md), with stand-ins only (fakes/BarStandIns.qml): nothing real is switched.
#  - both pages show the buttons and what they say; a press opens the card, a long press switches the thing and opens nothing;
#  - every card: what it says, and what a press on each of its keys asks for;
#  - Power: Lock on a press; the others only when held to the end: a click, letting go early or sliding off runs nothing, one at a time;
#  - Settings can hide a button and bring the simple page; the gear opens Settings;
#  - with movement off nothing moves and everything is still there.
# Throwaway home. SHOT=<dir> saves pictures (with the colours of your wallpaper, read only).
#   bash quickshell/tests/qml/barpanel.sh        exit 0 = pass
set -u
here="$(cd "$(dirname "$0")" && pwd)"
qs_root="$(cd "$here/../.." && pwd)"
tmp="$(mktemp -d)"
plugin="${XDG_DATA_HOME:-$HOME/.local/share}/yemi-shell/lib/qt-6/qml"
colours="${XDG_CACHE_HOME:-$HOME/.cache}/yemi-shell/colors.json"
. "$(dirname "$0")/throwaway-home.inc"
trap 'rm -rf "${tmp:?}"' EXIT
mkdir -p "$tmp/q" "$tmp/home/.cache/yemi-shell" "$tmp/state/quickshell" "$tmp/bin"
cp -a "$qs_root/." "$tmp/q/"
[ -n "${SHOT:-}" ] && [ -f "$colours" ] && cp "$colours" "$tmp/home/.cache/yemi-shell/"
for c in brightnessctl nmcli bluetoothctl wpctl pactl rfkill hyprsunset powerprofilesctl systemctl loginctl busctl uwsm; do
    printf '#!/bin/sh\necho "%s $*" >> "%s/calls"\n' "$c" "$tmp" > "$tmp/bin/$c"; chmod +x "$tmp/bin/$c"
done
echo '{"barStyle":"mac","schemaVersion":1}' > "$tmp/state/quickshell/flags.json"
cat > "$tmp/q/shell.qml" <<'QML'
import QtQuick
import QtTest
import Quickshell
import "qi/yemi/barpanel" as Panel
import "qi/yemi/notchcontrols/notchcontrols.js" as C
import "tests/qml/fakes" as Fakes
import "singletons" as S
ShellRoot {
    id: root
    property var bad: []
    property string wentTo: "nowhere"
    Fakes.BarStandIns { id: model; live: true; function openSettings(page) { root.wentTo = page } }
    FloatingWindow {
        id: w; implicitWidth: 460; implicitHeight: 720; color: "#0b0c0e"
        Rectangle { id: shot; width: 460; height: 720; gradient: Gradient { GradientStop { position: 0; color: "#33586b" } GradientStop { position: 1; color: "#1c2c36" } }
            Panel.BarPanel { id: panel; x: 44; y: 30; model: model } }
        TestCase { id: tc; when: false }
    }
    function find(item, name) { if (!item) return null; if (item.objectName === name && item.visible) return item; for (var c of item.children || []) { var x = find(c, name); if (x) return x } return null }
    function get(name) { var i = find(panel, name); if (!i) bad.push("nothing called " + name + " on '" + panel.page + "'"); return i }
    function press(name) { var i = get(name); if (i) tc.mouseClick(i) }
    function says(name, text) { var i = get(name); if (i && i.text !== text) bad.push(name + " says '" + i.text + "', not '" + text + "'") }
    function drag(name, f) { var i = get(name); if (i) tc.mouseClick(i, i.height / 2 + (i.width - i.height) * f, i.height / 2) }
    function did(what) { if (model.calls.indexOf(what) < 0) bad.push("never asked for '" + what + "': " + model.calls.slice(-6).join(", ")) }
    function page(name) { if (panel.page !== name) bad.push("on page '" + panel.page + "', not '" + name + "'") }
    function tile(key, text) { var i = get("tile-" + key); if (i && i.says !== text) bad.push(key + " says '" + i.says + "', not '" + text + "'") }
    function snap(n) { var s = Quickshell.env("SHOT"); if (s) shot.grabToImage(r => r.saveToFile(s + "/" + n + ".png")) }
    property real began: 0
    function ran(what) { var r = model.calls.filter(c => c.indexOf("power ") === 0).join(", "); if (r !== what) bad.push("ran '" + r + "', not '" + what + "'") }
    function holds(key, text) { var i = find(get("power-" + key), "holdLine"); if (i.text !== text) bad.push(key + " says '" + i.text + "', not '" + text + "'") }
    // [wait before it, what it does]; the wait can be what to wait for; a string is a picture, taken only with SHOT, with time for things to settle
    property var steps: [
        [900, () => {}],
        ["controls"], [10, () => { tile("wifi", "Studio"); tile("bluetooth", "Buds Pro"); tile("display", "64%, Night light on"); tile("volume", "48%"); tile("awake", "Off"); tile("quiet", "Off")
                     tile("battery", "82%"); if (panel.t < 0.3) bad.push("the clock stands still: " + panel.t) }],
        // a long press switches, and lets go without opening
        [10, () => tc.mousePress(get("tile-quiet"))], [() => model.quietOn, () => { tc.mouseRelease(get("tile-quiet")); page(""); if (!model.quietOn) bad.push("a long press did not switch Quiet") }],
        [10, () => tc.mousePress(get("tile-awake"))], [() => model.awakeOn, () => { tc.mouseRelease(get("tile-awake")); did("awake 60"); page("") }],
        [10, () => tc.mousePress(get("tile-volume"))], [() => model.muted, () => { tc.mouseRelease(get("tile-volume")); if (!model.muted) bad.push("a long press did not mute"); tile("volume", "Muted") }],
        [10, () => tc.mousePress(get("tile-battery"))], [() => model.mode === "saver", () => { tc.mouseRelease(get("tile-battery")); did("mode saver"); tile("battery", "82%"); if (get("tile-battery").name !== "Saver on") bad.push("the battery does not say that Saver is on") }],
        ["controls-night"], [10, () => { model.flip("volume"); model.flip("battery"); model.flip("quiet"); model.flip("awake"); press("settingsKey"); if (wentTo !== "") bad.push("the gear went to '" + wentTo + "'") }],
        // Wi-Fi
        [10, () => press("tile-wifi")], [900, () => { page("wifi"); did("scan"); says("cardTitle", "Wi-Fi"); says("wifiName", "Studio"); says("wifiNote", "Connected, strong signal"); get("wifiKey"); if (panel.needsKeyboard) bad.push("asks for the keyboard with nothing to type") }],
        ["wifi"], [10, () => press("dot-Neighbour 5G")], ["wifi-password"], [100, () => { says("wifiName", "Neighbour 5G"); says("wifiNote", "Needs a password"); if (!panel.needsKeyboard) bad.push("no keyboard for the password"); var f = get("wifiPassword"); if (f) f.text = "not a real one"; press("wifiJoin") }],
        [100, () => { did("join Neighbour 5G with a password"); says("wifiNote", "Joining…"); if (model.calls.join().indexOf("real") >= 0) bad.push("the password was kept"); model.net.connectionFailed("no") }],
        [100, () => { says("wifiNote", "Could not join. Try again"); press("dot-Cafe Aroma") }], [100, () => { says("wifiNote", "Open, no password"); press("wifiKey"); did("join Cafe Aroma"); model.net.arrive("Cafe Aroma") }],
        [100, () => { says("wifiName", "Cafe Aroma"); if (model.joining) bad.push("still joining"); press("wifiKey"); did("leave") }], [100, () => { says("wifiName", "Not connected"); says("wifiNote", "Pick a dot on the radar"); press("cardSwitch") }],
        ["wifi-off"], [100, () => { did("wifi false"); get("offText"); press("cardSwitch"); model.net.arrive("Studio") }], [10, () => press("cardBack")], [600, () => page("")],
        // Bluetooth
        [10, () => press("tile-bluetooth")], ["bluetooth"], [300, () => { page("bluetooth"); says("btName", "Buds Pro"); says("btNote", "Battery 76%"); if (!model.adapter.discovering) bad.push("does not look for devices"); if (find(panel, "device-D4")) bad.push("lists a device with no name"); press("device-C3") }],
        [100, () => { did("pair C3"); says("btName", "Pixel 8"); says("btNote", "Pairing…"); model.bt.set("C3", { paired: true, connected: true }) }], [100, () => { if (model.btBusy) bad.push("still pairing"); press("btKey") }],
        [100, () => { did("disconnect A1"); press("cardBack") }], [600, () => { if (model.adapter.discovering) bad.push("keeps looking after the card closed"); tile("bluetooth", "Pixel 8") }],
        // Display
        [10, () => press("tile-display")], ["display"], [300, () => { page("display"); says("brightBig", "64%"); says("nightText", C.kelvinText(3900)); drag("brightSlider", 0.2) }], [200, () => { did("light 0.20"); says("brightBig", "20%"); press("level-Full") }],
        [200, () => { did("light 1.00"); drag("warmSlider", 1) }], [250, () => { did("warmth 2500"); press("nightKey") }], [100, () => { says("nightText", "Off"); if (find(panel, "warmSlider")) bad.push("a warmth with the night light off"); press("level-Day") }], ["display-day"], [100, () => { model.flip("display"); press("cardBack") }],
        // Volume
        [600, () => press("tile-volume")], ["volume"], [300, () => { page("volume"); says("volumeBig", "48%"); says("outName", "Speakers"); drag("volumeSlider", 0.7) }], [100, () => { says("volumeBig", "70%"); press("muteKey") }],
        [100, () => { says("volumeBig", "Muted"); press("muteKey"); press("out-bluez.buds") }], [100, () => { did("output Buds Pro"); says("outName", "Buds Pro"); model.outAudio.muted = false; press("cardBack") }],
        // Stay awake
        [600, () => press("tile-awake")], [800, () => { page("awake"); says("awakeBig", "1:00 h"); says("awakeLine", "The screen sleeps as usual"); press("time-24"); press("awakeKey") }], [900, () => { did("awake 120"); says("awakeBig", "2:00 h"); says("awakeLine", "Awake until 10:28") }], ["awake"], [10, () => press("time-0")],
        [350, () => { did("awake -1"); says("awakeBig", "No end"); drag("awakeSlider", 0) }], [350, () => { did("awake 5"); says("awakeBig", "5 min"); press("awakeKey") }], [100, () => { did("asleep"); press("cardBack") }],
        // Do not disturb
        [600, () => press("tile-quiet")], [800, () => { page("quiet"); says("cardTitle", "Do not disturb"); says("quietName", "Off"); says("quietLine", "Everything pops up") }], ["quiet-off"], [10, () => press("quiet-game")],
        [900, () => { if (model.notes.level !== "game" || !model.quietOn) bad.push("the level was not set"); says("quietName", "Game mode"); says("quietLine", "3 notifications held back") }], ["quiet"], [10, () => press("cardSwitch")], [50, () => { if (model.quietOn) bad.push("the switch did not turn it off"); press("cardBack") }],
        // Battery
        [600, () => press("tile-battery")], [900, () => { page("battery"); says("batteryPct", "82%"); says("batteryLeft", "Full in 35 min"); says("modeLine", "The usual, good for everyday work") }], ["battery"], [10, () => press("mode-performance")],
        [50, () => { did("mode performance"); says("modeLine", "Everything at full speed"); model.power.plugged = false; model.power.charging = false; model.power.toEmpty = 15000; model.power.pct = 34 }], ["battery-low"], [100, () => { says("batteryLeft", "4 h 10 min left"); press("cardBack") }],
        // Power
        [600, () => press("powerKey")], ["power"], [900, () => { page("power"); says("cardTitle", "Power"); if (find(panel, "cardSwitch")) bad.push("Power has a switch"); for (var k of ["hibernate", "logout", "restart", "shutdown"]) press("power-" + k) }],
        [500, () => { ran(""); tc.mousePress(get("power-restart")) }], [500, () => { var r = get("power-restart"); if (r.level < 0.2 || r.level > 0.9) bad.push("Restart is " + r.level + " full"); holds("restart", "Keep holding…"); snap("power-hold") }],
        [10, () => tc.mouseRelease(get("power-restart"))], [600, () => { ran(""); holds("restart", "Hold to restart"); if (get("power-restart").level > 0) bad.push("the liquid stays after letting go"); tc.mousePress(get("power-shutdown")) }],
        [500, () => { var s = get("power-shutdown"); tc.mouseMove(s, s.width / 2, -40) }], [1300, () => { ran(""); if (get("power-shutdown").level > 0) bad.push("sliding off keeps filling"); tc.mouseRelease(get("power-shutdown"), 5, -40); model.live = false; tc.mousePress(get("power-logout")) }],
        [() => get("power-logout").full, () => { ran(""); tc.mouseRelease(get("power-logout")); model.live = true; press("cardBack") }], [600, () => press("powerKey")],
        [600, () => { began = Date.now(); tc.mousePress(get("power-shutdown")) }], [() => model.calls.indexOf("power shutdown") >= 0, () => { ran("power shutdown"); if (Date.now() - began < 1100) bad.push("Shut down after only " + (Date.now() - began) + " ms"); holds("shutdown", "Shutting down…"); if (find(get("power-shutdown"), "liquid")) bad.push("bubbles stand still over the words") }],
        [10, () => { tc.mouseRelease(get("power-shutdown")); tc.mousePress(get("power-restart")) }], ["power-done"], [() => model.calls.indexOf("left") >= 0, () => { tc.mouseRelease(get("power-restart")); press("power-lock"); ran("power shutdown"); model.calls = []; press("cardBack") }],
        [600, () => press("powerKey")], [600, () => { press("power-lock"); press("power-lock"); press("power-sleep"); ran("power lock"); did("left"); model.calls = []; press("cardBack") }], [600, () => press("powerKey")],
        [600, () => { press("power-sleep"); ran("power sleep"); model.calls = []; model.session.canHibernate = false; press("mode-saver") }],
        [300, () => { did("mode saver"); if (find(panel, "power-hibernate")) bad.push("Hibernate on a computer that cannot"); if (get("power-logout").width < 340) bad.push("Log out leaves a hole") }], ["power-no-hibernate"], [10, () => { model.session.canHibernate = true; press("cardBack") }],
        // no battery: the two keys share the row
        [600, () => { model.power.present = false }], [100, () => { if (find(panel, "tile-battery")) bad.push("a battery that is not there"); if (get("powerKey").width < 160) bad.push("the keys leave a hole") }], ["no-battery"], [10, () => { model.power.present = true; model.power.mode = "balanced" }],
        // the simple page
        [600, () => { model.power.pct = 82; S.Flags.barControlsAnimated = false }], [800, () => { if (find(panel, "tile-wifi")) bad.push("still the moving buttons") }], ["simple"], [10, () => press("key-wifi")],
        [100, () => { if (model.wifiOn) bad.push("the simple button did not switch"); press("key-wifi"); model.net.arrive("Studio"); press("key-night"); drag("level-volume", 0.3); drag("level-display", 0.5) }],
        [200, () => { did("night false"); if (Math.abs(model.volume - 0.3) > 0.02) bad.push("volume " + model.volume); did("light 0.50"); press("more-night") }], [500, () => { page("display"); press("cardBack") }], [500, () => { press("powerKey") }], [500, () => { page("power"); press("cardBack") }], [500, () => { wentTo = "nowhere"; press("settingsKey"); if (wentTo !== "") bad.push("the simple page's gear went to '" + wentTo + "'"); press("more-awake") }], [500, () => { page("awake"); press("cardBack") }],
        // switched off in Settings; no movement
        [500, () => { S.Flags.barControlsAnimated = true; S.Flags.barControlsOff = ["bluetooth", "quiet"] }], [700, () => { if (find(panel, "tile-bluetooth") || find(panel, "tile-quiet") || !find(panel, "tile-awake")) bad.push("the wrong buttons are hidden"); S.Flags.barControlsOff = []; panel.moving = false; panel.opened = false }],
        [50, () => { panel.opened = true }], [100, () => { var t = panel.t; still = t; get("tile-wifi"); if (get("tile-wifi").opacity < 1) bad.push("buttons still rise with movement off"); }], ["still"],
        [300, () => { if (panel.t !== still) bad.push("the clock runs with movement off"); press("tile-volume") }], [30, () => { page("volume"); says("cardTitle", "Volume"); panel.open("power", 0, 0) }],
        [100, () => { model.calls = []; tc.mousePress(get("power-restart")) }], [600, () => { if (find(get("power-restart"), "liquid")) bad.push("waves with movement off") }], ["power-still"], [() => model.calls.length > 0, () => { ran("power restart"); tc.mouseRelease(get("power-restart")) }]
    ]
    property real still: -1
    property int step: 0
    property int waited: 0
    Timer { id: run; interval: 700; running: true; onTriggered: {
        var now = root.steps[root.step];
        if (typeof now[0] === "function" && !now[0]() && root.waited < 4000) { root.waited += 30; run.interval = 30; run.start(); return }
        root.waited = 0;
        try { if (typeof now[0] === "string") root.snap(now[0]); else now[1]() } catch (e) { root.bad.push("step " + root.step + ": " + e) }
        root.step++;
        if (root.step < root.steps.length) {
            var wait = root.steps[root.step][0], shots = !!Quickshell.env("SHOT");
            run.interval = typeof now[0] === "string" ? (shots ? 120 : 1) : typeof wait === "string" ? (shots ? 1000 : 1) : typeof wait === "function" ? 30 : wait > 560 && !shots ? 300 : wait; run.start() }
        else { end.start() }
    } }
    Timer { id: end; interval: 400; onTriggered: { console.log("RESULT " + (root.bad.length ? "bad " + root.bad.join(" ;; ") : "ok")); Qt.quit() } }
}
QML
out="$(HOME="$tmp/home" XDG_CACHE_HOME="$tmp/home/.cache" XDG_STATE_HOME="$tmp/state" XDG_CONFIG_HOME="$tmp/home/.config" PATH="$tmp/bin:$PATH" SHOT="${SHOT:-}" \
    QML_IMPORT_PATH="$plugin" QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=rhi QSG_RHI_BACKEND=opengl QT_OPENGL=es2 timeout 75 quickshell -p "$tmp/q/shell.qml" 2>&1)"
problems="$(printf '%s\n' "$out" | grep -E "barpanel|BarStandIns|barmotion" | grep -E "is not a type|ReferenceError|TypeError|Cannot|Unable|unavailable|Binding loop|Error:" | sort -u | head -12)"
printf '%s\n' "$out" | grep -q "RESULT ok" && [ -z "$problems" ] && [ ! -s "$tmp/calls" ] && { echo "barpanel: ok"; exit 0; }
printf '%s\n' "$out" | grep -E "RESULT|caused by|is not a type|ERROR" | tail -8 | cut -c1-1800; printf '%s\n' "$problems"; [ -s "$tmp/calls" ] && { echo "a real tool was called:"; sort -u "$tmp/calls" | head -5; }
echo "barpanel: FAILED"; exit 1
