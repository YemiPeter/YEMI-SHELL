#!/usr/bin/env bash
# Joining a Wi-Fi network from the bar's controls, from end to end (owner, 2026-12-29: "I've never even tested what if I want to write in my password
# connecting a new device"): keys are pressed on the real card, the real services/Network.qml and the installed Quickshell do the work, and a pretend
# NetworkManager on a private bus answers (fakes/fakenm.py). The real Wi-Fi is never touched and no real password is used.
#  - networks never joined before are in the list while the card is open;
#  - a wrong password says so, asks again, and leaves nothing saved; the right one joins; a saved one whose password changed asks for the new one;
#  - the password reaches NetworkManager only, on no command line and in no log;
#  - an open network joins with one press; forgetting takes it out of NetworkManager.
# Throwaway home. SHOT=<dir> saves pictures.
#   bash quickshell/tests/qml/wifijoin.sh        exit 0 = pass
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
for c in brightnessctl bluetoothctl wpctl pactl rfkill hyprsunset powerprofilesctl; do
    printf '#!/bin/sh\necho "%s $*" >> "%s/calls"\n' "$c" "$tmp" > "$tmp/bin/$c"; chmod +x "$tmp/bin/$c"
done
echo '{"barStyle":"mac","schemaVersion":1}' > "$tmp/state/quickshell/flags.json"
cat > "$tmp/bin/nmcli" <<SH
#!/bin/sh
echo "nmcli \$*" >> "$tmp/nmcli"
case "\$*" in
    *"--rescan yes"*) sleep 1;;
    "-t -f UUID,TYPE connection show") printf 'u-1:802-11-wireless\nu-2:802-11-wireless\nu-3:802-11-wireless\nu-9:bluetooth\n';;
    *802-11-wireless.ssid*) printf 'u-1\n900\nStudio\n\nu-2\n500\nLibrary\n\nu-3\n0\nHotel Lagos\n';;
esac
SH
chmod +x "$tmp/bin/nmcli"
cat > "$tmp/q/shell.qml" <<'QML'
import QtQuick
import QtTest
import Quickshell
import "qi/yemi/barpanel" as Panel
import "services" as Svc
import "tests/qml/fakes" as Fakes
import "singletons" as S
ShellRoot {
    id: root
    property var bad: []
    Fakes.BarStandIns { id: model; live: true; net: Svc.Network }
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
    function type(text) { for (var c of text) tc.keyClick(c) }
    function net(n) { return model.networks.find(x => x.ssid === n) || {} }
    readonly property string home: "AT&T $Home"
    property var steps: [
        [900, () => { is("only the saved ones before", model.networks.map(n => n.ssid), ["Studio", "Library"]); panel.open("wifi", 100, 100) }],
        [() => !!net(home).ssid, () => { is("new ones are found", [net(home).saved, net(home).secure, net("Cafe").secure, net("Office").user], [false, true, false, true]) }],
        [700, () => press("dot-" + home)], [150, () => { says("wifiNote", "Needs a password"); is("typing goes to the password", get("wifiPassword").activeFocus, true); type("short"); tc.keyClick(Qt.Key_Return) }],
        [60, () => { says("wifiNote", "A password has 8 characters or more"); is("nothing asked yet", model.joining, ""); is("what was typed stays", get("wifiPassword").text, "short"); type("-wrong") }], ["join-password"],
        [60, () => { says("wifiNote", "Needs a password"); is("hidden", get("wifiPassword").displayText.indexOf("s"), -1); press("wifiEye"); is("shown", get("wifiPassword").displayText, "short-wrong"); tc.keyClick(Qt.Key_Return); says("wifiNote", "Joining…") }],
        [() => !model.joining, () => {}], [500, () => { says("wifiNote", "Wrong password. Try again"); is("asks again, empty, ready", [get("wifiPassword").text, get("wifiPassword").activeFocus], ["", true]); is("nothing left saved", net(home).saved, false) }], ["join-wrong"],
        [10, () => { type("right-one-26"); press("wifiJoin") }], [() => model.wifiName === home, () => { is("joined", [model.joining, model.joinError, net(home).saved], ["", "", true]) }],
        [300, () => { says("wifiName", home); says("wifiNote", "Connected, fair signal"); if (find(panel, "wifiPassword")) bad.push("still asks"); press("dot-Library") }], ["join-done"],
        // saved, but its password has changed since
        [150, () => { says("wifiNote", "Saved"); press("wifiKey") }], [() => !model.joining, () => {}], [500, () => { says("wifiNote", "Wrong password. Try again"); is("still saved", net("Library").saved, true); type("right-one-26"); tc.keyClick(Qt.Key_Return) }],
        [() => model.wifiName === "Library", () => {}], [300, () => { press("dot-Cafe") }], [150, () => { says("wifiNote", "Open, no password"); press("wifiKey") }], [() => model.wifiName === "Cafe", () => {}],
        // forgetting, in reach and out of reach
        [400, () => { press("dot-Library") }], [100, () => { press("wifiForget"); press("wifiForget") }], [900, () => { is("forgotten", net("Library").saved, false); says("wifiName", "Cafe"); press("listKey") }],
        [400, () => { press("net-Hotel Lagos") }], [50, () => { press("net-Hotel Lagos") }],
        [200, () => { press("wifiKey") }], [600, () => { is("left", model.wifiName, ""); press("cardBack") }]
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
cat > "$tmp/go.sh" <<'SH'
export DBUS_SYSTEM_BUS_ADDRESS="$DBUS_SESSION_BUS_ADDRESS"
python3 "$1/q/tests/qml/fakes/fakenm.py" "$1/nm" & fake=$!
for i in $(seq 50); do grep -q ready "$1/nm" 2>/dev/null && break; sleep 0.1; done
timeout 50 quickshell -p "$1/q/shell.qml" 2>&1 & shell=$!
sleep 1; for i in $(seq 200); do kill -0 $shell 2>/dev/null || break; tr '\0' ' ' < /dev/null; ps -eo args= | grep -F -e "right-one-26" -e "short-wrong" | grep -v grep >> "$1/seen"; sleep 0.1; done
wait $shell; kill $fake
SH
out="$(HOME="$tmp/home" XDG_CACHE_HOME="$tmp/home/.cache" XDG_STATE_HOME="$tmp/state" XDG_CONFIG_HOME="$tmp/home/.config" PATH="$tmp/bin:$PATH" SHOT="${SHOT:-}" \
    QML_IMPORT_PATH="$plugin" QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=rhi QSG_RHI_BACKEND=opengl QT_OPENGL=es2 dbus-run-session -- bash "$tmp/go.sh" "$tmp" 2>&1)"
fail=0
printf '%s\n' "$out" | grep -q "RESULT ok" || fail=1
problems="$(printf '%s\n' "$out" | grep -E "barpanel|services/Network" | grep -E "is not a type|ReferenceError|TypeError|Cannot|Unable|unavailable|Binding loop|Error:" | sort -u | head -12)"; [ -z "$problems" ] || fail=1
want='add AT&T $Home short-wrong|refused AT&T $Home |forget AT&T $Home |add AT&T $Home right-one-26|joined AT&T $Home |activate Library |refused Library |update Library right-one-26|activate Library |joined Library |add Cafe |joined Cafe |forget Library |leave  '
got="$(python3 -I -c 'import json,sys; print("|".join("%s %s %s" % (d["did"], d.get("ssid",""), d.get("psk","")) for d in map(json.loads, open(sys.argv[1])) if d["did"] not in ("ready", "scan", "set")))' "$tmp/nm")"
[ "$got" = "$want" ] || { echo "NetworkManager was asked for:"; echo "  $got"; echo "not:"; echo "  $want"; fail=1; }
grep -q '"scan"' "$tmp/nm" || { echo "never looked for networks"; fail=1; }
grep -q "connection delete u-3" "$tmp/nmcli" || { echo "the network out of reach was not forgotten"; fail=1; }
{ grep -rlE "right-one-26|short-wrong" "$tmp/nmcli" "$tmp/home" "$tmp/state"; printf '%s\n' "$out" | grep -E "right-one-26|short-wrong"; cat "$tmp/seen"; } 2>/dev/null | grep -q . && { echo "the password was seen on a command line, in a file or in the log"; fail=1; }
[ ! -s "$tmp/calls" ] || { echo "a real tool was called:"; sort -u "$tmp/calls" | head -5; fail=1; }
[ "$fail" = 0 ] && { echo "wifijoin: ok"; exit 0; }
printf '%s\n' "$out" | grep -E "RESULT|caused by|is not a type|ERROR" | tail -8 | cut -c1-1800; printf '%s\n' "$problems"
echo "wifijoin: FAILED"; exit 1
