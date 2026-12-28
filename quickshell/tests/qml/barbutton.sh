#!/usr/bin/env bash
# The bar's controls button (owner, 2026-12-28; docs/BAR.md; qi/yemi/bar/ControlsButton.qml, BarBattery.qml), with stand-ins only.
#  - its battery charges as the owner's own does, without the part where it grows: plugged in it is green in that very moment and as
#    wide as before, a shine crosses the level and the bolt beats; full it is green and still; unplugged it is in the button's ink;
#  - a green that can be read on a light pill and without a pill; all in the button's ink while the controls are open;
#  - with movement off it is green and nothing moves; on the real bar that is also so while the bar is away or hidden;
#  - a cable, a weak signal, no connection, sound off, no battery; what it says to a screen reader; a press.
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
        readonly property alias model: m
        readonly property alias key: k
        width: 190; height: 36
        Fakes.BarStandIns { id: m }
        YemiBar.ControlsButton { id: k; model: m; mode: c.mode; barInk: c.barInk; backed: c.backed; open: c.open; moving: c.moving; onPressed: root.presses++ }
    }
    FloatingWindow {
        id: w; implicitWidth: 640; implicitHeight: 300; color: "#0b0c0e"
        Rectangle { id: shot; width: 640; height: 300; color: "#33586b"
            Rectangle { x: 200; y: 104; width: 200; height: 48; color: "#d9e2e8" }
            Item { width: 640; height: 44; YemiBar.Bar { id: bar; hostWindow: w; model: main.model; apps: QtObject { property var apps: [] } } }
            Case { id: main; x: 10; y: 60 }
            Case { id: still; x: 210; y: 60; moving: false }
            Case { id: lit; x: 410; y: 60; open: true }
            Case { id: pale; x: 10; y: 110; mode: "dark"; barInk: root.dark }
            Case { id: bareDark; x: 210; y: 110; backed: false; barInk: root.dark }
            Case { id: bare; x: 410; y: 110; backed: false }
            Case { id: other; x: 10; y: 160 }
        }
        TestCase { id: tc; when: false }
    }
    function find(item, name) { if (!item) return null; if (item.objectName === name) return item; for (var c of item.children || []) { var x = find(c, name); if (x) return x } return null }
    function part(c, name) { return find(c.key, name) }
    function hex(c) { return String(Qt.rgba(c.r, c.g, c.b, 1)) }
    function is(what, a, b) { if (a !== b) bad.push(what + ": " + a + ", not " + b) }
    function power(c, plugged, charging, pct) { c.model.power.pct = pct; c.model.power.plugged = plugged; c.model.power.charging = charging; c.model.power.full = plugged && !charging }
    // the battery as it is drawn: its small end, its outline and (no shine over it) its level; the lines are less than two pixels wide
    // and never cover a whole one, so the nearest of nine pixels counts, and it need not be exact
    function drawn(c, what, colour) {
        var b = part(c, "bar-battery").children[0], g = tc.grabImage(shot), want = Qt.color(colour), shine = part(c, "bar-shine").visible;
        for (var spot of [["small end", 24.5, 7], ["outline", 6, 1], ["level", 5.5, 7]]) {
            var at = b.mapToItem(shot, spot[1] * 22 / 26, 7 + (spot[2] - 7) * 22 / 26), off = 9, seen = "";
            for (var i = 0; i < 9; i++) {
                var p = g.pixel(Math.floor(at.x) + i % 3 - 1, Math.floor(at.y) + Math.floor(i / 3) - 1), d = Math.abs(p.r - want.r) + Math.abs(p.g - want.g) + Math.abs(p.b - want.b);
                if (d < off) { off = d; seen = String(p) }
            }
            if (off > 0.4 && !(shine && spot[0] === "level")) bad.push(what + ": the " + spot[0] + " is drawn in " + seen + ", not " + want);
        }
    }
    // the bolt is whole: one half on the level, the other beside it, each in a colour that can be seen there
    function bolt(c, what, on, beside) {
        var a = part(c, "bar-bolt"), b = part(c, "bar-bolt-beside"), s = part(c, "bar-shine"), end = (s.x + s.width) * 22 / 26;
        is(what + ": the bolt on the level", hex(a.color), on); is(what + ": the bolt beside it", hex(b.color), hex(beside));
        if (Math.abs(a.parent.width - end) > 0.01 || Math.abs(b.parent.x - end) > 0.01 || Math.abs(b.parent.x + b.parent.width - 22) > 0.01 || Math.abs(a.parent.x + a.x - b.parent.x - b.x) > 0.01) bad.push(what + ": the bolt is not whole");
    }
    // colour now, bolt, and whether it moves
    function battery(c, what, colour, bolt, runs) {
        is(what + ": the colour", hex(part(c, "bar-percent").color), hex(Qt.color(colour)));
        is(what + ": the bolt", part(c, "bar-bolt").visible, bolt); is(what + ": the shine", part(c, "bar-shine").visible, runs);
        if (!runs) { is(what + ": the clock", part(c, "bar-battery").t, 0); is(what + ": the beat", part(c, "bar-bolt").scale, 1) }
    }
    property real wide: 0
    property var seen: []
    // look until the shine has crossed the level and the bolt has beaten, however slow the computer is; six seconds at most
    function look() {
        seen.push([part(main, "bar-shine").at, part(main, "bar-bolt").scale]);
        var at = seen.map(s => s[0]), beat = seen.map(s => s[1]);
        if (Math.max(...at) - Math.min(...at) >= 1 && Math.max(...beat) >= 1.1) return true;
        if (seen.length < 40) return false;
        bad.push("it does not move: the shine " + at.map(x => x.toFixed(2)) + ", the bolt " + beat.map(x => x.toFixed(2)));
    }
    property var steps: [
        () => { for (var c of [main, still, lit, pale, bareDark, bare, other]) power(c, false, false, 64) },
        () => { battery(main, "on battery", light, false, false); drawn(main, "on battery", light); wide = main.key.implicitWidth;
                // plugged in: green in that very moment, before anything can have moved
                power(main, true, true, 64); battery(main, "just plugged in", P.TEAL, true, true) },
        () => { is("plugged in: how wide", main.key.implicitWidth, wide); drawn(main, "plugged in", P.TEAL); bolt(main, "plugged in", "#000000", light) }, look,
        () => { power(main, true, false, 100); battery(main, "full", P.TEAL, true, false) },
        () => { drawn(main, "full", P.TEAL); is("full: how wide it may get", main.key.implicitWidth < wide + 12, true);
                power(main, false, false, 64); battery(main, "unplugged", light, false, false) },
        () => { drawn(main, "unplugged", light); is("unplugged: how wide", main.key.implicitWidth, wide); is("no movement: how wide", still.key.implicitWidth, wide);
                for (var c of [still, lit, pale, bareDark, bare]) power(c, true, true, 64);
                battery(still, "movement off", P.TEAL, true, false) },
        () => {}, () => {},
        () => { battery(still, "movement off, later", P.TEAL, true, false); drawn(still, "movement off", P.TEAL);
                var ink = lit.key.paint.ink; is("lit: the colour", hex(part(lit, "bar-percent").color), hex(ink)); drawn(lit, "lit", ink); bolt(lit, "lit", hex(ink) === "#111111" ? "#ffffff" : "#000000", ink);
                battery(pale, "light pill", "#0f766e", true, true); drawn(pale, "light pill", "#0f766e"); bolt(pale, "light pill", "#ffffff", dark);
                battery(bareDark, "no pill, dark text", "#0f766e", true, true); drawn(bareDark, "no pill, dark text", "#0f766e");
                battery(bare, "no pill, light text", P.TEAL, true, true); drawn(bare, "no pill, light text", P.TEAL);
                lit.open = false },
        () => {}, () => { is("closed again", hex(part(lit, "bar-percent").color), hex(Qt.color(P.TEAL))); snap() },
        // what the other icons say
        () => { var k = other.key, m = other.model, link = part(other, "bar-link"), sound = part(other, "bar-sound");
                is("Wi-Fi", link.name + link.opacity, "wifi1"); is("sound", sound.name, "volume");
                m.net.networks = [{ ssid: "Far", strength: 22, active: true, isSecure: true }]; is("a weak signal", link.name + link.opacity, "wifi21");
                m.net.networks = []; is("not connected", link.name + link.opacity, "wifi0.4");
                m.net.wired = true; is("a cable", link.name + link.opacity, "cable1");
                m.sound.out.audio.muted = true; is("sound off", sound.name, "mute");
                is("its words", k.Accessible.name, "Controls: Cable connected, sound off, battery 64 percent");
                power(other, true, true, 64); is("its words, charging", k.Accessible.name, "Controls: Cable connected, sound off, battery 64 percent, charging");
                m.power.present = false; is("no battery", part(other, "bar-battery").visible, false); is("no battery: its words", k.Accessible.name, "Controls: Cable connected, sound off") },
        () => { if (other.key.implicitWidth > wide - 50) bad.push("no battery leaves a hole: " + other.key.implicitWidth + " of " + wide);
                tc.mouseClick(other.key); is("a press", presses, 1);
                // on the real bar: it stops while the bar is away or hidden
                power(main, true, true, 64); var b = find(bar, "bar-controls"); is("the bar's battery moves", b.moving, true); is("and is there", find(b, "bar-shine").visible, true);
                bar.overviewVisible = true; is("behind the overview", b.moving, false); bar.overviewVisible = false; bar.anchors.topMargin = -44; is("hidden", b.moving, false); bar.anchors.topMargin = 0; is("back", b.moving, true) }
    ]
    function snap() { var s = Quickshell.env("SHOT"); if (s) shot.grabToImage(r => r.saveToFile(s + "/bar-button.png")) }
    property int step: 0
    Timer { interval: 150; repeat: true; running: true; onTriggered: {
        // a step that says false is done again
        if (root.step < root.steps.length) { var done = true; try { done = root.steps[root.step]() } catch (e) { root.bad.push("step " + root.step + ": " + e) } if (done !== false) root.step++ }
        else { console.log(root.bad.length ? "BARBUTTON FAIL " + root.bad.join(" | ") : "BARBUTTON PASS"); Qt.quit() } } }
}
QML
out="$(HOME="$tmp/home" XDG_CONFIG_HOME="$tmp/home/.config" XDG_STATE_HOME="$tmp/state" XDG_CACHE_HOME="$tmp/cache" SHOT="${SHOT:-}" \
    QML_IMPORT_PATH="$plugin" QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=rhi QSG_RHI_BACKEND=opengl QT_OPENGL=es2 \
    timeout 40 quickshell -p "$tmp/q/shell.qml" 2>&1 | sed -E 's/\x1b\[[0-9;]*m//g')"
fail=0
printf '%s\n' "$out" | grep -q "BARBUTTON PASS" || { printf '%s\n' "$out" | tail -25 | cut -c1-1500; fail=1; }
printf '%s\n' "$out" | grep -E "yemi/bar/" | grep -E "is not a type|ReferenceError|TypeError|Unable to assign|Binding loop" && fail=1
# nobody at the computer: it stands still (the monitor needs a real desktop, so only that it is asked)
grep -q '!nobody.isIdle' "$qs_root/qi/yemi/bar/Bar.qml" || { echo "the bar does not stop its battery when nobody is there"; fail=1; }
[ "$fail" = 0 ] && echo "barbutton: ok"
exit "$fail"
