#!/usr/bin/env bash
# The drawer that the controls button and the date pull out (owner, 2026-12-29; docs/BAR.md), with the real bar, the real cards and
# stand-ins for the devices. In one window, so without the layer-shell window around it (PopWindow; the whole shell shows that).
#  - the bar tells where its buttons are; the drawer ends where the date's pill ends, in every design of the date, and is joined to its button;
#  - it opens in order, is as high as its card, follows it when the card grows, and closes to nothing; then no clock runs;
#  - the button and the date are one piece with it for as long as it is out; the date alone keeps its own look;
#  - the rows come one after another, once; coming back from a card they rise as before;
#  - from one to the other: never both at once in full; turned round half way; no movement; without a button.
# SHOT=<dir> saves pictures.   bash quickshell/tests/qml/drawer.sh        exit 0 = pass
set -u
here="$(cd "$(dirname "$0")" && pwd)"
qs_root="$(cd "$here/../.." && pwd)"
tmp="$(mktemp -d)"
plugin="${XDG_DATA_HOME:-$HOME/.local/share}/yemi-shell/lib/qt-6/qml"   # before HOME is a throwaway
. "$(dirname "$0")/throwaway-home.inc"
trap 'rm -rf "${tmp:?}"' EXIT
mkdir -p "$tmp/q" "$tmp/home" "$tmp/state/quickshell"
cp -a "$qs_root/." "$tmp/q/"
echo '{"barStyle":"mac","schemaVersion":1}' > "$tmp/state/quickshell/flags.json"
cat > "$tmp/q/shell.qml" <<'QML'
import QtQuick
import QtTest
import Quickshell
import qs.qi.services
import "qi/yemi/bar" as YemiBar
import "qi/yemi/barpanel" as Panel
import "qi/yemi/barpanel/drawer.js" as D
import "qi/yemi/barboard" as Board
import "services" as Svc
import "tests/qml/fakes" as Fakes
import "singletons" as S
ShellRoot {
    id: root
    property var bad: []
    property int step: -1
    Fakes.BarStandIns { id: devices }
    Board.BoardModel { id: notes; open: Svc.BarControls.board; onLeave: Svc.BarControls.close() }
    component Case: Panel.Drawer {
        id: c
        property string what
        readonly property var at: (Svc.BarControls.places[bar.screenName] ?? {})[what]
        anchors.fill: parent
        place: ({ x0: at ? at[0] : 0, x1: at ? at[1] : 0, edge: (Svc.BarControls.places[bar.screenName] ?? { edge: 988 }).edge })
        opened: Svc.BarControls.opened && Svc.BarControls.what === what
        swap: Svc.BarControls.swapped
        onOutChanged: Svc.BarControls.pulled(what, out)
        onWarmChanged: Svc.BarControls.warmed(what, warm)
        Binding { target: c.item; property: "free"; value: 780 }
    }
    FloatingWindow {
        id: w; implicitWidth: 1000; implicitHeight: 860
        Rectangle { id: shot; width: 1000; height: 860; gradient: Gradient { GradientStop { position: 0; color: "#7a3a34" } GradientStop { position: 1; color: "#26161a" } }
            Item { width: 1000; height: 44; YemiBar.Bar { id: bar; hostWindow: w; model: devices; apps: QtObject { property var apps: [] } } }
            Case { id: ctl; what: "controls"; body: Panel.BarPanel { model: devices; card: Svc.BarControls.card } }
            Case { id: day; what: "board"; body: Board.BarBoard { model: notes } } }
        TestCase { id: tc; when: false }
    }
    function find(item, name) { if (!item || item.visible === false) return null; if (item.objectName === name) return item; for (var c of item.children || []) { var x = find(c, name); if (x) return x } return null }
    function get(name, where) { var i = find(where || bar, name); if (!i) bad.push("nothing called " + name + " (step " + step + ")"); return i }
    function is(what, a, b) { var x = JSON.stringify(a), y = JSON.stringify(b); if (x !== y) bad.push(what + ": " + x + ", not " + y) }
    function near(what, a, b, by) { if (!(Math.abs(a - b) <= by)) bad.push(what + ": " + a + ", not " + b) }
    function edges(i) { var x = i.mapToItem(shot, 0, 0).x; return [x, x + i.width] }
    function whole(where, d) { if (d.place.x0 % 1 || d.place.x1 % 1) bad.push(where + ": the button ends on half a pixel: " + d.place.x0 + ", " + d.place.x1) }
    function snap(n) { var s = Quickshell.env("SHOT"); if (s) shot.grabToImage(r => r.saveToFile(s + "/drawer-" + n + ".png")) }
    // every frame while something moves
    // the tiles lie on the drawer: lighter than it, and their text can be read, with the accent and with others in its place
    function lum(c) { var f = v => v <= 0.03928 ? v / 12.92 : Math.pow((v + 0.055) / 1.055, 2.4); return 0.2126 * f(c.r) + 0.7152 * f(c.g) + 0.0722 * f(c.b) }
    function tiles() {
        var L = S.Look, k = L.drawerLean, lean = (c, a) => Qt.tint(c, Qt.rgba(a.r, a.g, a.b, k));
        for (var a of [L.accent, Qt.color("#ffe000"), Qt.color("#ffffff"), Qt.color("#101a6b"), Qt.color("#ff2020")]) {
            var low = lum(lean(L.cardBottom, a)), high = lum(lean(L.cardTop, a)), back = lum(lean(L.stage, a));
            if (!(high > low && low > back * 1.15)) bad.push("the tiles do not stand out in " + a + ": " + [high, low, back]);
            for (var t of [["text", L.text, 4.5], ["dim text", L.tileDim, 3]]) if ((lum(t[1]) + 0.05) / (high + 0.05) < t[2]) bad.push(t[0] + " on a tile in " + a + ": " + ((lum(t[1]) + 0.05) / (high + 0.05)).toFixed(2));
        }
        is("the tiles' colours", [String(L.tileTop), String(L.tileBottom), String(L.drawer(1))], [L.cardTop, L.cardBottom, L.stage].map(c => String(lean(c, L.accent))));
    }
    property var film: []
    function apart(p, q) { return Math.max(Math.abs(p.r - q.r), Math.abs(p.g - q.g), Math.abs(p.b - q.b)) }
    FrameAnimation { running: true; onTriggered: if (ctl.out || day.out) root.film.push({ two: ctl.out ? root.apart(ctl.back, Qt.tint(S.Look.stage, find(bar, "bar-controls").lean)) : 0, a: ctl.way.a, b: ctl.way.b, c: day.way.b, rows: ctl.item ? ctl.item.pull.slice() : [], hangs: ctl.item && ctl.out ? ctl.item.mapToItem(shot, 0, ctl.item.height).y - ctl.form.bottom : 0 }) }
    readonly property bool still: { ctl.tick; day.tick; return ctl.way.still && day.way.still }
    function joined(d, button, where) {
        var e = edges(button); whole(where, d);
        near(where + ": joined on the left", d.place.x0, e[0], 0.01); near(where + ": joined on the right", d.place.x1, e[1], 0.01);
        is(where + ": open", [d.out, d.way.b, d.form.top], [true, 1, D.NECK]); near(where + ": as high as its card", d.form.bottom, D.NECK + d.item.height, 0.01);
        var p = d.item.mapToItem(shot, 0, 0); near(where + ": its card, across", p.x, d.form.left, 0.01); near(where + ": its card, down", p.y, D.NECK, 0.01);
    }
    readonly property var pill: find(bar, "date-pill")
    property var looks: ["twotone", "tiles", "light", "badge", "split", "plain"]
    property var steps: [
        [1500, () => { ShellConfig.options.topbar.clockTextVisible = true; ShellConfig.options.topbar.clockVisible = true; S.Flags.barClock = "twotone" }],
        [400, () => { is("closed", [ctl.out, day.out, ctl.form.bottom], [false, false, D.FOOT]); if (pill) bad.push("the date has the drawer's pill while it is closed"); tiles(); film = []; tc.mouseClick(get("bar-controls")) }],
        [() => still && ctl.out, () => { joined(ctl, get("bar-controls"), "controls"); near("it ends with the date's pill", ctl.form.right, edges(get("menubar-date"))[1] - 8, 0.01);
            var spread = film.findIndex(f => f.a > 0.5), ran = film.findIndex(f => f.b > 0.5); if (!(spread >= 0 && spread < ran)) bad.push("the top does not spread first: " + spread + ", " + ran);
            if (Math.min(...film.map(f => f.rows[3])) > -5) bad.push("the rows come all at once"); if (film.some(f => Math.abs(f.hangs) > 0.01)) bad.push("what is in it does not come along"); is("the rows at rest", ctl.item.pull, [0, 0, 0, 0]); is("open, nothing runs", ctl.running, false);
            is("the buttons came with it", [get("tile-wifi", ctl).opacity, get("tile-wifi", ctl).rises], [1, false]); is("one piece", [String(get("bar-controls").paint.back), get("bar-controls").lean.a.toFixed(2)], [String(S.Look.stage), S.Look.drawerLean.toFixed(2)]);
            if (String(S.Look.drawer(1)) === String(S.Look.stage)) bad.push("the drawer has nothing of the accent"); if (film.some(f => f.two > 0.012)) bad.push("the button and its drawer are two colours on the way"); snap("controls") }],
        // a card inside: higher or lower, the drawer goes along; back: the buttons rise as before
        [10, () => tc.mouseClick(get("tile-wifi", ctl))], [900, () => { get("cardHead", ctl); near("it follows its card", ctl.form.bottom, D.NECK + ctl.item.height, 0.01); ctl.item.back() }],
        [60, () => { is("back: they rise", get("tile-wifi", ctl).rises, true) }],
        // to the other one
        [900, () => { film = []; tc.mouseClick(get("menubar-date")) }],
        [60, () => { is("it waits", [ctl.out, day.out, day.way.c], [true, true, 0]) }],
        [() => still, () => { if (film.some(f => f.b > 0.35 && f.c > 0.35)) bad.push("both are out at once"); is("only the board", [ctl.out, day.out, Svc.BarControls.controlsOut, Svc.BarControls.boardOut], [false, true, false, true]);
            joined(day, pill, "board"); near("straight on the right", day.form.right, day.place.x1, 0.01); is("the date belongs to it", [pill.opacity, String(pill.color)], [1, String(S.Look.drawer(1))]); is("in the accent", String(day.back), String(S.Look.drawer(1))); snap("board") }],
        // closing: the date is one piece with it until it is gone
        [10, () => { film = []; tc.mouseClick(get("menubar-date")) }], [90, () => { is("closing", [Svc.BarControls.opened, day.out, pill.opacity], [false, true, 1]) }],
        [() => still, () => { is("closed again", [day.out, Svc.BarControls.boardOut, day.form.bottom], [false, false, D.FOOT]); film = [] }],
        [300, () => { if (pill) bad.push("the date keeps the drawer's pill"); is("nothing runs", [ctl.running, day.running], [false, false]) }],
        // half way and back
        [10, () => tc.mouseClick(get("bar-controls"))], [170, () => { film = []; tc.mouseClick(get("bar-controls")) }],
        [() => still, () => { is("turned round", ctl.out, false); if (film[0] && film[0].b > 0.9) bad.push("it was not half way") }],
        // every design of the date
        ...looks.map(k => [[10, () => { S.Flags.barClock = k }], [150, () => { ctl.moving = day.moving = false; Svc.BarControls.show("board", bar.screenName, "") }],
            [200, () => { var c = get("barClock-" + k); joined(day, pill, k); near(k + ": straight on the right", day.form.right, edges(pill)[1], 0.01);
                if (edges(pill)[0] > edges(c)[0] + 0.01 || edges(pill)[1] < edges(c)[1] - 0.01) bad.push(k + ": the date sticks out of its pill"); if (!day.way.still) bad.push("movement off, and it moves"); snap("date-" + k) }], [40, () => Svc.BarControls.close()]]).reduce((a, b) => a.concat(b), []),
        [50, () => { is("movement off: closed at once", day.out, false); S.Flags.barControls = false; Svc.BarControls.open(bar.screenName, "") }],
        [200, () => { is("no button: a card of its own", [ctl.loose, ctl.form.top, ctl.form.right - ctl.form.left, ctl.out], [true, D.NECK, 372, true]); snap("loose"); Svc.BarControls.close() }],
        [50, () => { S.Flags.barControls = true }],
    ]
    Timer { id: next; running: true; interval: 100; onTriggered: root.go() }
    property int waited: 0
    function go() {
        if (!steps) { console.log("RESULT bad: no steps"); return Qt.quit() }
        var s = steps[step + 1];
        if (!s) { console.log(bad.length ? "RESULT bad " + bad.join(" ;; ") : "RESULT ok"); return Qt.quit() }
        if (typeof s[0] === "function") { if (!s[0]() && waited < 200) { waited++; next.interval = 16; return next.start() } if (waited >= 200) bad.push("waited too long before step " + (step + 1)) }
        waited = 0; step++; try { s[1]() } catch (e) { bad.push("step " + step + ": " + e) }
        var n = steps[step + 1]; next.interval = n && typeof n[0] === "number" ? n[0] : 16; next.start();
    }
}
QML
out="$(HOME="$tmp/home" XDG_CONFIG_HOME="$tmp/home/.config" XDG_STATE_HOME="$tmp/state" XDG_CACHE_HOME="$tmp/home/.cache" SHOT="${SHOT:-}" \
    QML_IMPORT_PATH="$plugin" QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=rhi QSG_RHI_BACKEND=opengl QT_OPENGL=es2 \
    timeout 45 env -u WAYLAND_DISPLAY -u HYPRLAND_INSTANCE_SIGNATURE -u NIRI_SOCKET quickshell -p "$tmp/q/shell.qml" 2>&1 | sed -E 's/\x1b\[[0-9;]*m//g')"
fail=0
printf '%s\n' "$out" | grep -q "RESULT ok" || { printf '%s\n' "$out" | grep -E "RESULT|caused by|is not a type|ERROR" | tail -12 | cut -c1-4000; fail=1; }
printf '%s\n' "$out" | grep -E "yemi/bar|services/BarControls" | grep -E "is not a type|ReferenceError|TypeError|Unable to assign|Binding loop|Cannot" | sort -u | head -12 | cut -c1-300 | grep . && fail=1
[ "$fail" = 0 ] && echo "drawer: ok"
exit "$fail"
