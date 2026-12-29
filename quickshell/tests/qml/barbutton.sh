#!/usr/bin/env bash
# The bar's controls button (owner, 2026-12-28; docs/BAR.md; qi/yemi/bar/ControlsButton.qml, BarBattery.qml), with stand-ins only.
#  - its battery, with the number inside and without it (Settings): plugged in it is green in that very moment and as wide as before, a
#    shine crosses the level and the bolt beats; full it is green and still; unplugged it is in the button's ink; red when nearly empty;
#  - a green that can be read on a light pill and without a pill; all in the button's ink while the controls are open;
#  - with movement off it is green and nothing moves; on the real bar that is also so while the bar is away or hidden;
#  - the Wi-Fi's parts spring up one after another, the outer ones leave on a weak signal, a line crosses it when off; a cable;
#  - Bluetooth: off, nothing connected, earbuds, headphones, another device; it turns round in the middle without getting stuck;
#  - no battery, no Bluetooth; what it says to a screen reader; a press.
# Throwaway home. SHOT=<dir> saves a picture of every case.
#   bash quickshell/tests/qml/barbutton.sh        exit 0 = pass
set -u
here="$(cd "$(dirname "$0")" && pwd)"
qs_root="$(cd "$here/../.." && pwd)"
tmp="$(mktemp -d)"
plugin="${XDG_DATA_HOME:-$HOME/.local/share}/yemi-shell/lib/qt-6/qml"
. "$(dirname "$0")/throwaway-home.inc"
trap 'rm -rf "${tmp:?}"' EXIT
mkdir -p "$tmp/q" "$tmp/home" "$tmp/state/quickshell"
cp -a "$qs_root/." "$tmp/q/"
echo '{"barStyle":"mac","schemaVersion":1}' > "$tmp/state/quickshell/flags.json"
cat > "$tmp/q/shell.qml" <<'QML'
import QtQuick
import QtTest
import Quickshell
import "qi/yemi/bar" as YemiBar
import "qi/yemi/notchpower/notchpower.js" as P
import "tests/qml/fakes" as Fakes
import "singletons"
ShellRoot {
    id: root
    property var bad: []
    property int presses: 0
    readonly property color light: "#e8e8ec"
    readonly property color dark: "#17171a"
    component Case: Item {
        id: c
        property string mode: "auto"
        property color barInk: root.light
        property bool backed: true
        property bool open: false
        property bool moving: true
        property bool percent: true
        readonly property alias model: m
        readonly property alias key: k
        width: 190; height: 36
        Fakes.BarStandIns { id: m }
        YemiBar.ControlsButton { id: k; model: m; mode: c.mode; barInk: c.barInk; backed: c.backed; open: c.open; moving: c.moving; percent: c.percent; onPressed: root.presses++ }
    }
    FloatingWindow {
        id: w; implicitWidth: 640; implicitHeight: 300; color: "#0b0c0e"
        Rectangle { id: shot; width: 640; height: 300; color: "#33586b"
            Rectangle { x: 200; y: 104; width: 200; height: 48; color: "#d9e2e8" }
            Item { width: 640; height: 44; YemiBar.Bar { id: bar; hostWindow: w; model: main.model; apps: QtObject { property var apps: [] } } }
            Case { id: main; x: 10; y: 60 }
            Case { id: still; x: 210; y: 60; moving: false }
            Case { id: lit_; x: 410; y: 60; open: true }
            Case { id: pale; x: 10; y: 110; mode: "dark"; barInk: root.dark }
            Case { id: bareDark; x: 210; y: 110; backed: false; barInk: root.dark }
            Case { id: bare; x: 410; y: 110; backed: false }
            Case { id: other; x: 10; y: 160 }
            Case { id: plain; x: 210; y: 160 }
        }
        TestCase { id: tc; when: false }
    }
    function find(item, name) { if (!item) return null; if (item.objectName === name) return item; for (var c of item.children || []) { var x = find(c, name); if (x) return x } return null }
    function part(c, name) { return find(c.key, name) }
    function hex(c) { return String(Qt.rgba(c.r, c.g, c.b, 1)) }
    function is(what, a, b) { var x = Array.isArray(a) ? a.join(", ") : a, y = Array.isArray(b) ? b.join(", ") : b; if (x !== y) bad.push(what + ": " + x + ", not " + y) }
    function power(c, plugged, charging, pct) { c.model.power.pct = pct; c.model.power.plugged = plugged; c.model.power.charging = charging; c.model.power.full = plugged && !charging }
    // the battery's colours as they are on the picture: its level (no shine over it), its empty part, and the number cut out of it
    function drawn(c, what, colour) {
        var body = part(c, "bar-battery-body"), g = tc.grabImage(shot), want = Qt.color(colour), number = c.key.percent, off = 9, seen = "";
        if (part(c, "bar-shine").visible) return;
        for (var y = 5; y < 10; y++) { var at = body.mapToItem(shot, number ? 2 : 5, y), p = g.pixel(Math.round(at.x), Math.round(at.y)), d = Math.abs(p.r - want.r) + Math.abs(p.g - want.g) + Math.abs(p.b - want.b); if (d < off) { off = d; seen = String(p) } }
        if (off > 0.15) bad.push(what + ": the level is drawn in " + seen + ", not " + want);
        if (number && part(c, "bar-battery-rest").width > 6) { var r = body.mapToItem(shot, body.width - 2, body.height / 2), q = g.pixel(Math.round(r.x), Math.round(r.y)); if (Math.abs(q.r - want.r) + Math.abs(q.g - want.g) + Math.abs(q.b - want.b) < 0.2) bad.push(what + ": the empty part looks full, " + q) }
    }
    // without the number the bolt is whole: one half on the level, the other beside it, each in a colour that can be seen there
    function bolt(c, what, on, beside) {
        var a = part(c, "bar-bolt"), b = part(c, "bar-bolt-beside"), body = part(c, "bar-battery-body"), end = c.key.percent ? 0 : 3 + part(c, "bar-battery-level").width;
        is(what + ": both halves", a.visible && b.visible, true);
        is(what + ": the bolt on the level", hex(a.color), on); is(what + ": the bolt beside it", hex(b.color), hex(beside));
        if (Math.abs(a.parent.width - end) > 0.01 || Math.abs(b.parent.x - end) > 0.01 || Math.abs(b.parent.x + b.parent.width - body.width) > 0.01 || Math.abs(a.parent.x + a.x - b.parent.x - b.x) > 0.01) bad.push(what + ": the bolt is not whole");
    }
    // colour now, bolt, and whether it moves
    function battery(c, what, colour, plugged, runs) {
        var name = c.key.percent ? "bar-bolt-number" : "bar-bolt";
        is(what + ": the colour", hex(part(c, "bar-battery-level").color), hex(Qt.color(colour)));
        is(what + ": the bolt", part(c, name).visible, plugged); is(what + ": the shine", part(c, "bar-shine").visible, runs);
        if (!runs) { is(what + ": the clock", part(c, "bar-battery").t, 0); is(what + ": the beat", part(c, name).scale, 1) }
    }
    function lit(c) { return [0, 1, 2].map(i => part(c, "wifiPart" + i).spring.value) }
    // the Wi-Fi's parts and the line through it, looked at often: how far each went and which came first
    property var film: []
    Timer { interval: 16; repeat: true; running: true; onTriggered: root.film.push({ wifi: root.lit(main), strike: root.part(main, "wifiStrike").grow.value, blue: root.part(main, "blueIcon").scale, kind: root.part(main, "bar-bluetooth").kind }) }
    function first(i, over) { return film.findIndex(f => f.wifi[i] > over) }
    function net(c, strength, on) { c.model.net.wifiEnabled = on !== false; c.model.net.networks = strength ? [{ ssid: "Studio", strength: strength, active: true, isSecure: true }] : [] }
    function devices(c, list) { c.model.bt.devices = list.map((d, i) => c.model.bt.dev(d[0], d[1], "Z" + i, true, true, 0.5)) }
    property real wide: 0
    property var seen: []
    // look until the shine has crossed the level and the bolt has beaten, however slow the computer is; six seconds at most
    function look() {
        seen.push([part(main, "bar-shine").at, part(main, "bar-bolt-number").scale]);
        var at = seen.map(s => s[0]), beat = seen.map(s => s[1]);
        if (Math.max(...at) - Math.min(...at) >= 1 && Math.max(...beat) >= 1.1) return true;
        if (seen.length < 40) return false;
        bad.push("it does not move: the shine " + at.map(x => x.toFixed(2)) + ", the bolt " + beat.map(x => x.toFixed(2)));
    }
    property var steps: [
        () => { for (var c of [main, still, lit_, pale, bareDark, bare, other]) power(c, false, false, 64); plain.percent = false; power(plain, false, false, 64) },
        () => { battery(main, "on battery", light, false, false); drawn(main, "on battery", light); battery(plain, "no number", light, false, false); drawn(plain, "no number", light); wide = main.key.implicitWidth;
                is("the number", [part(main, "bar-percent").text, part(main, "bar-percent").parent.visible, part(plain, "bar-percent").parent.visible], ["64", true, false]);
                // plugged in: green in that very moment, before anything can have moved
                power(main, true, true, 64); battery(main, "just plugged in", P.TEAL, true, true); power(plain, true, true, 64); battery(plain, "no number, plugged in", P.TEAL, true, true) },
        () => { is("plugged in: how wide", main.key.implicitWidth, wide); bolt(plain, "no number, plugged in", "#000000", light) }, look,
        () => { power(main, true, false, 100); battery(main, "full", P.TEAL, true, false); power(plain, true, false, 100) },
        () => { drawn(main, "full", P.TEAL); is("full: how wide", main.key.implicitWidth, wide); var r = part(main, "bar-percent").parent; if (r.width > 29) bad.push("full: the bolt and 100 do not fit, " + r.width); snap("full");
                power(main, false, false, 64); battery(main, "unplugged", light, false, false); power(plain, false, false, 12); battery(plain, "no number, nearly empty", P.RED, false, false) },
        () => { drawn(main, "unplugged", light); is("unplugged: how wide", main.key.implicitWidth, wide); is("no movement: how wide", still.key.implicitWidth, wide);
                power(main, false, false, 15); battery(main, "nearly empty", P.RED, false, false); power(main, false, false, 16); battery(main, "not yet nearly empty", light, false, false);
                for (var c of [still, lit_, pale, bareDark, bare]) power(c, true, true, 64);
                battery(still, "movement off", P.TEAL, true, false) },
        () => {}, () => {},
        () => { battery(still, "movement off, later", P.TEAL, true, false); drawn(still, "movement off", P.TEAL);
                is("open: its back is the drawer's", hex(Qt.color(lit_.key.paint.back)), hex(Qt.color(lit_.key.lk.stage))); is("open: the battery stays green", hex(part(lit_, "bar-battery-level").color), hex(Qt.color(P.TEAL)));
                battery(pale, "light pill", "#0f766e", true, true); is("light pill: the number", hex(part(pale, "bar-percent").color), "#f3f4f6");
                battery(bareDark, "no pill, dark text", "#0f766e", true, true); battery(bare, "no pill, light text", P.TEAL, true, true);
                lit_.open = false },
        () => {}, () => { is("closed again", hex(part(lit_, "bar-battery-level").color), hex(Qt.color(P.TEAL))); snap("battery") },
        // Wi-Fi: it leaves, comes back part by part, gets weak, is switched off and on
        () => { net(main, 0) }, () => {}, () => {}, () => {}, () => {},
        () => { is("not connected: its parts", lit(main), [0, 0, 0]); is("not connected: no line", part(main, "wifiStrike").visible, false); film = []; net(main, 88) },
        () => {}, () => {}, () => {}, () => {}, () => {}, () => {}, () => {}, () => {},
        () => { is("connected: its parts", lit(main), [1, 1, 1]); var at = [0, 1, 2].map(i => first(i, 0.5)); if (!(at[0] >= 0 && at[0] < at[1] && at[1] < at[2])) bad.push("the parts do not come one after another: " + at);
                for (var i = 0; i < 3; i++) { var top = Math.max(...film.map(f => f.wifi[i])); if (top < 1.08) bad.push("part " + i + " does not bounce: " + top) }
                film = []; net(main, 22) },
        () => {}, () => {}, () => {}, () => {}, () => {},
        () => { is("a weak signal: its parts", lit(main), [1, 0, 0]); var out = [1, 2].map(i => film.findIndex(f => f.wifi[i] < 0.5)); if (!(out[1] >= 0 && out[1] < out[0])) bad.push("the outer part does not leave first: " + out);
                if (Math.max(...film.map(f => f.wifi[2])) < 1.05) bad.push("the outer part does not bounce out"); snap("weak"); film = []; net(main, 0, false) },
        () => {}, () => {}, () => {}, () => {}, () => {}, () => {},
        () => { is("off: its parts", lit(main), [0, 0, 0]); is("off: the line", part(main, "wifiStrike").grow.value, 1); if (Math.max(...film.map(f => f.strike)) < 1.08) bad.push("the line does not spring"); snap("off");
                // on and off again before it is done: it ends where it should
                net(main, 88) }, () => { net(main, 0, false) }, () => { net(main, 88) },
        () => {}, () => {}, () => {}, () => {}, () => {}, () => {}, () => {}, () => {},
        () => { is("after going to and fro", lit(main), [1, 1, 1]); is("no line", part(main, "wifiStrike").visible, false);
                net(still, 0, false); is("movement off: at once", [lit(still)[2], part(still, "wifiStrike").grow.value], [0, 1]); net(still, 88); is("movement off: back at once", lit(still), [1, 1, 1]) },
        // Bluetooth: what is connected, and what the button says about it
        () => { is("earbuds", [part(main, "bar-bluetooth").kind, part(main, "blueIcon").opacity], ["buds", 1]); film = []; devices(main, [["WH-1000XM5", "audio-headset"]]); devices(still, [["WH-1000XM5", "audio-headset"]]);
                is("movement off: the headset at once", part(still, "bar-bluetooth").kind, "head") },
        () => {}, () => {}, () => {}, () => {}, () => {}, () => {}, () => {}, () => {},
        () => { is("a headset", [part(main, "bar-bluetooth").kind, part(main, "blueIcon").scale], ["head", 1]); var i = film.findIndex(f => f.kind === "head"), before = film.slice(0, i), after = film.slice(i);
                if (i < 1 || before[before.length - 1].blue > 0.6) bad.push("the earbuds did not bounce out first: " + (i < 1 ? i : before[before.length - 1].blue)); if (Math.max(...after.map(f => f.blue)) < 1.08) bad.push("the headset did not spring in");
                snap("headset"); devices(main, [["MX Master", "input-mouse"]]) }, () => { main.model.bt.adapter.enabled = false }, () => {}, () => {}, () => {}, () => {}, () => {}, () => {}, () => {},
        () => { is("Bluetooth off", [part(main, "bar-bluetooth").kind, part(main, "bar-bluetooth").faint, part(main, "blueStrike").grow.value, part(main, "bar-bluetooth").runs], ["bluetooth", true, 1, false]); snap("bluetooth-off") },
        () => { var k = other.key, m = other.model, cable = part(other, "bar-cable"), wifi = part(other, "bar-wifi"); is("Wi-Fi", [wifi.visible, cable.visible, wifi.bars], [true, false, 3]);
                is("its words", k.Accessible.name, "Controls: Wi-Fi Studio, Buds Pro connected, battery 64 percent");
                m.bt.devices = []; is("nothing connected", [m.blue.kind, m.blue.faint, m.blue.crossed], ["bluetooth", true, false]);
                m.net.wired = true; is("a cable", [wifi.visible, cable.visible], [false, true]); is("no speaker", find(k, "bar-sound"), null);
                power(other, true, true, 64); is("its words, charging", k.Accessible.name, "Controls: Cable connected, no Bluetooth device, battery 64 percent, charging");
                m.power.present = false; is("no battery", part(other, "bar-battery").visible, false); m.bt.adapter = null; is("no Bluetooth", part(other, "bar-bluetooth").visible, false); is("neither: its words", k.Accessible.name, "Controls: Cable connected") },
        () => { is("neither leaves a hole", other.key.implicitWidth, 18 + 28);
                tc.mouseClick(other.key); is("a press", presses, 1);
                // on the real bar: it stops while the bar is away or hidden
                main.model.bt.adapter.enabled = true; power(main, true, true, 64); var b = find(bar, "bar-controls"); is("the bar's battery moves", b.moving, true); is("and is there", find(b, "bar-shine").visible, true);
                bar.overviewVisible = true; is("behind the overview", b.moving, false); bar.overviewVisible = false; bar.anchors.topMargin = -44; is("hidden", b.moving, false); bar.anchors.topMargin = 0; is("back", b.moving, true);
                Flags.barBatteryPercent = false; is("the switch in Settings", b.percent, false); is("and the battery", find(b, "bar-battery").number, false); Flags.barBatteryPercent = true }
    ]
    function snap(n) { var s = Quickshell.env("SHOT"); if (s) shot.grabToImage(r => r.saveToFile(s + "/bar-" + n + ".png")) }
    property int step: 0
    Timer { interval: 150; repeat: true; running: true; onTriggered: {
        // a step that says false is done again
        if (root.step < root.steps.length) { var done = true; try { done = root.steps[root.step]() } catch (e) { root.bad.push("step " + root.step + ": " + e) } if (done !== false) root.step++ }
        else { console.log(root.bad.length ? "BARBUTTON FAIL " + root.bad.join(" | ") : "BARBUTTON PASS"); Qt.quit() } } }
}
QML
out="$(HOME="$tmp/home" XDG_CONFIG_HOME="$tmp/home/.config" XDG_STATE_HOME="$tmp/state" XDG_CACHE_HOME="$tmp/cache" SHOT="${SHOT:-}" \
    QML_IMPORT_PATH="$plugin" QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=rhi QSG_RHI_BACKEND=opengl QT_OPENGL=es2 \
    timeout 50 quickshell -p "$tmp/q/shell.qml" 2>&1 | sed -E 's/\x1b\[[0-9;]*m//g')"
fail=0
printf '%s\n' "$out" | grep -q "BARBUTTON PASS" || { printf '%s\n' "$out" | tail -25 | cut -c1-1500; fail=1; }
printf '%s\n' "$out" | grep -E "yemi/bar/" | grep -E "is not a type|ReferenceError|TypeError|Unable to assign|Binding loop" && fail=1
# nobody at the computer: it stands still (the monitor needs a real desktop, so only that it is asked)
grep -q '!nobody.isIdle' "$qs_root/qi/yemi/bar/Bar.qml" || { echo "the bar does not stop its battery when nobody is there"; fail=1; }
[ "$fail" = 0 ] && echo "barbutton: ok"
exit "$fail"
