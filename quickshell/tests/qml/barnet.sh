#!/usr/bin/env bash
# The Wi-Fi and Bluetooth cards of the bar's controls (owner, 2026-12-29: "there's no search buttons, manage Wi-Fi devices"), with stand-ins only
# (fakes/BarStandIns.qml): nothing real is searched, joined, paired or forgotten. Real passwords and joining: wifijoin.sh.
#  - Search asks and says that it is looking; for Bluetooth a second press stops it; leaving the card stops looking;
#  - forgetting always takes two presses, and the first one is taken back by itself;
#  - every saved network and every device can be reached, also with twenty of them and with long names.
# Throwaway home. SHOT=<dir> saves pictures.
#   bash quickshell/tests/qml/barnet.sh        exit 0 = pass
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
for c in brightnessctl nmcli bluetoothctl wpctl pactl rfkill hyprsunset powerprofilesctl; do
    printf '#!/bin/sh\necho "%s $*" >> "%s/calls"\n' "$c" "$tmp" > "$tmp/bin/$c"; chmod +x "$tmp/bin/$c"
done
echo '{"barStyle":"mac","schemaVersion":1}' > "$tmp/state/quickshell/flags.json"
cat > "$tmp/q/shell.qml" <<'QML'
import QtQuick
import QtTest
import Quickshell
import "qi/yemi/barpanel" as Panel
import "qi/yemi/barpanel/barpanel.js" as P
import "tests/qml/fakes" as Fakes
import "singletons" as S
ShellRoot {
    id: root
    property var bad: []
    Fakes.BarStandIns { id: model; live: true }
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
    function did(what) { if (model.calls.indexOf(what) < 0) bad.push("never asked for '" + what + "': " + model.calls.slice(-6).join(", ")) }
    function snap(n) { var s = Quickshell.env("SHOT"); if (s) shot.grabToImage(r => r.saveToFile(s + "/" + n + ".png")) }
    function is(what, a, b) { var x = JSON.stringify(a), y = JSON.stringify(b); if (x !== y) bad.push(what + ": " + x + ", not " + y) }
    function count(what) { return model.calls.filter(c => c === what).length }
    function word(key) { return get(key).label }
    function inside(name) { var i = get(name), t = find(panel, "tiles"); if (!i || !t) return false; var y = i.mapToItem(t, 0, 0).y; return y >= -1 && y + i.height <= t.height + 1 }
    property var many: []
    property var steps: [
        [600, () => { is("nobody looks before", model.net.lookers, 0); panel.open("wifi", 100, 100) }],
        [700, () => { is("the card looks", [model.net.lookers, count("scan"), count("saved")], [1, 1, 1]); is("says so", word("searchKey"), "Searching…"); press("searchKey"); is("not twice at once", count("scan"), 1); model.net.scanning = false }],
        [60, () => { is("done looking", word("searchKey"), "Search"); press("searchKey"); is("Search looks again", count("scan"), 2); model.net.scanning = false; press("wifiForget") }], ["wifi"],
        // the network in use: two presses; one alone is taken back
        [300, () => { is("one press forgets nothing", [count("forget Studio"), word("wifiForget")], [0, "Press again to forget Studio"]); if (find(panel, "wifiKey")) bad.push("Disconnect is still beside the question") }], ["wifi-forget"],
        [() => word("wifiForget") === "Forget Studio", () => { is("taken back by itself", word("wifiForget"), "Forget Studio"); get("wifiKey"); press("wifiForget"); is("asking again", word("wifiForget"), "Press again to forget Studio"); press("dot-Library") }],
        [100, () => { says("wifiName", "Library"); is("another network: not asked for that one", word("wifiForget"), "Forget Library"); press("listKey") }],
        // all the saved ones, also out of reach
        [500, () => { is("the saved ones", ["Studio", "Library", "Hotel Lagos"].map(n => (get("net-" + n) || {}).note), ["Connected", "In reach", "Out of reach"]); if (find(panel, "dot-Library")) bad.push("the radar shows under the list"); is("no jump", get("net-Studio").mapToItem(shot, 0, 0).y > 0, true); press("net-Hotel Lagos") }],
        [100, () => { is("one press forgets nothing", [count("forget Hotel Lagos"), get("net-Hotel Lagos").asking], [0, true]) }], ["wifi-saved"],
        [50, () => { press("net-Hotel Lagos"); did("forget Hotel Lagos") }],
        [150, () => { if (find(panel, "net-Hotel Lagos")) bad.push("still in the list"); press("listKey") }], [150, () => { get("dot-Library");
                // twenty networks, a long name, one that asks for a user name
                many = [{ ssid: "Studio", strength: 88, active: true, isSecure: true }, { ssid: "Office with a very long name indeed", strength: 77, isSecure: true, needsUser: true }];
                for (var i = 0; i < 18; i++) many.push({ ssid: "House " + i, strength: 70 - i * 3, isSecure: true }); model.net.networks = many.map(n => Object.assign({ active: false }, n)) }],
        [900, () => { is("the ones without a place", word("moreKey"), "+7 more") }], ["wifi-many"], [10, () => press("moreKey")],
        [300, () => { get("net-House 17"); if (inside("net-House 17")) bad.push("no scrolling needed for nineteen?"); find(panel, "tiles").contentY = find(panel, "tiles").contentHeight - find(panel, "tiles").height; is("the last one can be reached", inside("net-House 17"), true); press("net-House 17") }],
        [200, () => { says("wifiName", "House 17"); says("wifiNote", "Needs a password"); get("wifiPassword"); is("the keyboard is asked for", panel.needsKeyboard, true) }], ["wifi-all"],
        [10, () => { find(panel, "tiles").contentY = 0 }], [60, () => { press("net-Office with a very long name indeed") }],
        [100, () => { says("wifiNote", "Needs a user name, which can not be typed here yet"); if (find(panel, "wifiPassword") || find(panel, "wifiKey")) bad.push("offers a password alone where a user name is needed"); if (get("wifiName").width > 312) bad.push("a long name runs out") }], ["wifi-user"],
        [10, () => press("cardBack")], [600, () => { is("nobody looks after", model.net.lookers, 0); panel.open("bluetooth", 200, 100) }],
        // Bluetooth
        [700, () => { is("looks when it opens", [model.adapter.discovering, word("searchKey")], [true, "Searching, stop"]); press("searchKey"); is("a press stops it", [model.adapter.discovering, word("searchKey")], [false, "Search"]); press("searchKey"); is("and looks again", model.adapter.discovering, true) }], ["bt"],
        [10, () => { press("listKey") }], [150, () => { is("tidying up", [word("listKey"), model.adapter.discovering], ["Done", false]); get("device-B2"); if (find(panel, "device-C3")) bad.push("offers to forget one that is not saved"); press("device-B2") }],
        [100, () => { is("one press forgets nothing", [count("forget B2"), count("connect B2"), get("device-B2").asking], [0, 0, true]) }], ["bt-forget"],
        [50, () => { press("device-B2"); did("forget B2") }], [150, () => { if (find(panel, "device-B2")) bad.push("still there"); says("btList", "No other saved devices"); press("listKey"); press("btForget") }],
        [100, () => { is("the connected one", [count("forget A1"), word("btForget")], [0, "Press again to forget Buds Pro"]) }], ["bt-connected"], [50, () => { press("btForget"); did("forget A1") }],
        [150, () => { says("btName", "Nothing connected"); var l = []; for (var i = 0; i < 14; i++) l.push(model.bt.dev("Device number " + i, "phone", "Z" + (10 + i), i % 2 === 0, false, 0)); model.bt.devices = l }],
        [300, () => { get("device-Z23"); if (inside("device-Z23")) bad.push("fourteen without scrolling?"); var t = find(panel, "tiles"); t.contentY = t.contentHeight - t.height; is("the last device can be reached", inside("device-Z23"), true); if (panel.height > 640) bad.push("the panel is " + panel.height + " high") }], ["bt-many"],
        [10, () => { panel.opened = false }], [50, () => { is("stops looking with the panel", model.adapter.discovering, false); panel.moving = false; panel.opened = true; panel.open("wifi", 0, 0) }],
        [100, () => { get("dot-House 0"); press("listKey") }], [60, () => { get("net-Studio") }]
    ]
    property real still: -1
    property int step: 0
    property int waited: 0
    Timer { id: run; interval: 700; running: true; onTriggered: {
        var now = root.steps[root.step];
        if (typeof now[0] === "function" && !now[0]() && root.waited < 9000) { root.waited += 30; run.interval = 30; run.start(); return }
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
    QML_IMPORT_PATH="$plugin" QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=rhi QSG_RHI_BACKEND=opengl QT_OPENGL=es2 timeout 60 quickshell -p "$tmp/q/shell.qml" 2>&1)"
problems="$(printf '%s\n' "$out" | grep -E "barpanel|BarStandIns" | grep -E "is not a type|ReferenceError|TypeError|Cannot|Unable|unavailable|Binding loop|Error:" | sort -u | head -12)"
printf '%s\n' "$out" | grep -q "RESULT ok" && [ -z "$problems" ] && [ ! -s "$tmp/calls" ] && { echo "barnet: ok"; exit 0; }
printf '%s\n' "$out" | grep -E "RESULT|caused by|is not a type|ERROR" | tail -8 | cut -c1-1800; printf '%s\n' "$problems"; [ -s "$tmp/calls" ] && { echo "a real tool was called:"; sort -u "$tmp/calls" | head -5; }
echo "barnet: FAILED"; exit 1
