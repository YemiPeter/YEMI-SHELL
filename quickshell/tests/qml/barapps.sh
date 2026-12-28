#!/usr/bin/env bash
# The open apps on the left of the bar (owner, 2026-12-28; docs/BAR.md; qi/yemi/bar/BarApps.qml), with pretend apps only: nothing
# here can touch a real window.
#  - an icon for each app, in order; the one in use is lit and shows its name, a long one is cut;
#  - a press goes to the app and closes the controls; opening, closing or using an app keeps the other icons as they are;
#  - App name off, Background off (a line under the one in use), Open apps off, nothing open;
#  - more than fit: a number, a press on it goes to one that is hidden; never as far as the island;
#  - an app without an icon gets the plain one, and our own black drawings are seen on the dark strip; the words for a screen reader; gone while the overview is up.
# Then the real list (services/RunningApps.qml), only read: it loads, and every entry has a name.
# Throwaway home. SHOT=<dir> saves pictures.
#   bash quickshell/tests/qml/barapps.sh        exit 0 = pass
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
import "services" as Svc
import "singletons" as S
import "tests/qml/fakes" as Fakes
ShellRoot {
    id: root
    property var bad: []
    property var went: []
    readonly property string art: "file://" + Quickshell.shellDir + "/assets/icons/"
    function app(id, name, focused, icon) { return { appId: id, name: name, icon: icon === undefined ? art + "github-symbolic.svg" : icon, focused: !!focused, toplevels: [] } }
    QtObject { id: fake; property var apps: []; function focus(id) { root.went.push(id) } }
    Fakes.BarStandIns { id: model }
    FloatingWindow { id: w; implicitWidth: 1366; implicitHeight: 60; color: "#33586b"
        Rectangle { id: shot; width: 1366; height: 60; color: "#33586b"; YemiBar.Bar { id: bar; hostWindow: w; model: model; apps: fake } }
        TestCase { id: tc; when: false } }
    function find(item, name) { if (!item) return null; if (item.objectName === name) return item; for (var c of item.children || []) { var x = find(c, name); if (x) return x } return null }
    function is(what, a, b) { if (JSON.stringify(a) !== JSON.stringify(b)) bad.push(what + ": " + JSON.stringify(a) + ", not " + JSON.stringify(b)) }
    readonly property var strip: find(bar, "bar-apps")
    function cell(id) { return find(strip, "app-" + id) }
    function part(id, n) { return find(cell(id), n) }
    function icons() { var o = []; for (var c of cell(fake.apps[0].appId).parent.children) if (c.modelData && c.visible) o.push([c.x, c.modelData]); return o.sort((a, b) => a[0] - b[0]).map(x => x[1]) }
    function snap(n) { var s = Quickshell.env("SHOT"); if (s) shot.grabToImage(r => r.saveToFile(s + "/apps-" + n + ".png")) }
    function use(id) { fake.apps = fake.apps.map(a => Object.assign({}, a, { focused: a.appId === id })) }
    property var kept: null
    // the brightest pixel of an app's icon
    function bright(id) { var g = tc.grabImage(shot), p = cell(id).mapToItem(shot, 4, 3), m = 0; for (var x = 0; x < 22; x++) for (var y = 0; y < 22; y++) { var c = g.pixel(p.x + x, p.y + y); m = Math.max(m, (c.r + c.g + c.b) / 3) } return m }
    property var steps: [
        () => { is("nothing open", strip.visible, false); fake.apps = [app("web", "Firefox"), app("term", "Kitty", true), app("plain", "No Icon", false, ""), Object.assign(app("brand", "Brand"), { drawn: true })] },
        () => { is("the icons", [strip.visible, icons()], [true, ["web", "term", "plain", "brand"]]); is("seen on the dark strip", [bright("plain") > 0.6, bright("brand") > 0.6, bright("web") > 0.6], [true, true, false]); is("where", [strip.x, strip.y, strip.height], [12, 8, 36]);
                is("an icon alone", [cell("web").width, part("web", "app-name").visible, part("web", "app-lit").color.a], [30, false, 0]);
                is("in use", [cell("term").width, part("term", "app-name").text, part("term", "app-name").visible, part("term", "app-lit").color.a > 0.1], [46 + part("term", "app-name").width, "Kitty", true, true]);
                is("the plain icon", [part("plain", "app-generic").visible, part("web", "app-generic").visible], [true, false]);
                is("words", [cell("web").Accessible.name, cell("term").Accessible.name], ["Go to Firefox", "Go to Kitty, in use"]);
                is("the line", part("term", "app-line").visible, false); snap("named");
                Svc.BarControls.open("", ""); tc.mouseClick(cell("web")); is("a press", went, ["web"]); is("closes the controls", Svc.BarControls.opened, false);
                kept = cell("plain"); use("web") },
        () => { is("another in use", [cell("term").width, part("web", "app-name").visible], [30, true]); fake.apps = fake.apps.slice(1).concat([app("new", "A very long name for an app that goes on")]); use("new") },
        () => { is("one closed, one opened", icons(), ["term", "plain", "brand", "new"]); is("the others stay", cell("plain") === kept, true); is("a long name", [part("new", "app-name").width, part("new", "app-name").truncated], [120, true]); snap("long"); S.Flags.barAppName = false },
        () => { is("App name off", [cell("new").width, part("new", "app-name").visible, part("new", "app-lit").color.a > 0.1, part("new", "app-line").visible], [30, false, true, false]); snap("icons"); S.Flags.barBackground = false },
        () => { is("Background off", [find(strip, "apps-back").color.a, part("new", "app-lit").color.a, part("new", "app-line").visible, part("term", "app-line").visible], [0, 0, true, false]); snap("bare"); S.Flags.barAppName = true },
        () => { is("Background off, with the name", [part("new", "app-line").visible, part("new", "app-name").visible], [false, true]); snap("bare-named"); S.Flags.barBackground = true; S.Flags.barAppIcons = false },
        () => { is("Open apps off", strip.visible, false); S.Flags.barAppIcons = true; fake.apps = Array.from({ length: 20 }, (_, i) => app("a" + i, "App " + i, i === 19)) },
        () => { var n = icons().length; is("too many: the last is the one in use", icons()[n - 1], "a19"); is("the number", [find(strip, "apps-more").visible, find(strip, "apps-more-text").text], [true, "+" + (20 - n)]);
                if (n < 4 || strip.x + strip.width > 1366 / 2 - 330) bad.push("too many: " + n + " icons, as far as " + (strip.x + strip.width)); snap("many");
                went = []; tc.mouseClick(find(strip, "apps-more")); is("a press on the number", went, [strip.fit.rest[0]]); bar.overviewVisible = true },
        () => { is("behind the overview", strip.opacity, 0);
                var real = Svc.RunningApps.apps; if (!real || real.some(a => !a.name || !a.appId || a.icon === undefined)) bad.push("the real list: " + JSON.stringify((real || []).map(a => [a.appId, a.name, a.icon])));
                is("the shell's own window", ["org.yemishell.Settings", "org.quickshell"].map(id => [Svc.RunningApps.look(id).name, !!Svc.RunningApps.look(id).icon]), [["Settings", true], ["Settings", true]]); is("a brand", /arch-symbolic/.test(Svc.RunningApps.brandIcon("archlinux")), true) }
    ]
    property int step: 0
    // The next step comes when nothing on the strip has moved or changed colour for four looks in a row (a busy computer takes longer
    // than any fixed wait), or after five seconds, and then the step says what is wrong.
    function look(i) { return !i ? "" : [i.x, i.width, i.opacity, i.visible, i.color ? i.color.a : ""].join() + "(" + Array.from(i.children || []).map(look).join(";") + ")" }
    property string seen: ""
    property int still: 0
    property int looks: 0
    Timer { interval: 90; repeat: true; running: true; onTriggered: {
        var now = root.look(root.strip); root.still = now === root.seen ? root.still + 1 : 0; root.seen = now
        if (++root.looks < 55 && root.still < 4) return
        root.looks = 0; root.still = 0
        if (root.step < root.steps.length) { try { root.steps[root.step]() } catch (e) { root.bad.push("step " + root.step + ": " + e) } root.step++ }
        else { console.log(root.bad.length ? "BARAPPS FAIL " + root.bad.join(" | ") : "BARAPPS PASS"); Qt.quit() } } }
}
QML
out="$(HOME="$tmp/home" XDG_CONFIG_HOME="$tmp/home/.config" XDG_STATE_HOME="$tmp/state" XDG_CACHE_HOME="$tmp/cache" SHOT="${SHOT:-}" \
    QML_IMPORT_PATH="$plugin" QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=rhi QSG_RHI_BACKEND=opengl QT_OPENGL=es2 \
    timeout 75 quickshell -p "$tmp/q/shell.qml" 2>&1 | sed -E 's/\x1b\[[0-9;]*m//g')"
fail=0
printf '%s\n' "$out" | grep -q "BARAPPS PASS" || { printf '%s\n' "$out" | tail -25 | cut -c1-1500; fail=1; }
printf '%s\n' "$out" | grep -E "yemi/bar/|RunningApps" | grep -E "is not a type|ReferenceError|TypeError|Unable to assign|Binding loop" && fail=1
[ "$fail" = 0 ] && echo "barapps: ok"
exit "$fail"
