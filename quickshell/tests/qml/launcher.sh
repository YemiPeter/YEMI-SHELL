#!/usr/bin/env bash
# The full-screen launcher of the island and Mac styles (owner, 2026-12-28; docs/LAUNCHER.md; modules/island/launcher/LauncherView.qml),
# drawn off-screen with 45 pretend apps (their "program" only writes a file in the throwaway home):
#  - eight across, five down, names under the tiles, two pages with their dots; nothing marked when it opens;
#  - wheel, dot, drag and arrows turn or move; typing marks the first match, Enter starts it, Escape closes;
#  - a press on an app starts that app once and closes; a press beside the apps closes, one on the search field does not;
#  - no icon: two letters; no match: a line that says so; no tiles are kept while it is closed; motion 0: nothing moves;
#  - a dark tile only behind an icon without a square of its own, sharp corners rounded; the highlight holds icon and name;
#  - a theme's icons are drawn on the main thread;
#  - the Mac style's Super+Space, dock icon and the like open it, on the screen in use; the wallpaper key does not.
# SHOT=<dir> saves pictures.
#   bash quickshell/tests/qml/launcher.sh        exit 0 = pass
set -u
here="$(cd "$(dirname "$0")" && pwd)"
qs_root="$(cd "$here/../.." && pwd)"
tmp="$(mktemp -d)"
plugin="${XDG_DATA_HOME:-$HOME/.local/share}/yemi-shell/lib/qt-6/qml"
. "$(dirname "$0")/throwaway-home.inc"
trap 'rm -rf "${tmp:?}"' EXIT
mkdir -p "$tmp/q" "$tmp/state/quickshell" "$tmp/data/applications"
cp -a "$qs_root/." "$tmp/q/"
echo '{"barStyle":"mac","schemaVersion":1}' > "$tmp/state/quickshell/flags.json"
for i in $(seq -w 1 45); do
    printf '[Desktop Entry]\nType=Application\nName=App %s\nExec=sh -c "echo %s >> %s/started"\nIcon=%s\n' "$i" "$i" "$tmp" \
        "$([ "$i" = 02 ] || echo "$tmp/q/assets/icons/github-symbolic.svg")" > "$tmp/data/applications/app$i.desktop"
done
sed -i 's/^Icon=.*/Icon=pretend-themed/' "$tmp/data/applications/app03.desktop"
svg() { printf '<svg xmlns="http://www.w3.org/2000/svg" width="%s" height="%s">%s</svg>' "$2" "$3" "$4" > "$tmp/$1.svg"; sed -i "s|^Icon=.*|Icon=$tmp/$1.svg|" "$tmp/data/applications/app$1.desktop"; }
svg 04 56 56 '<rect x="4" y="4" width="48" height="48" rx="11" fill="#28f"/>'       # its own square
svg 05 56 56 '<rect width="56" height="56" fill="#f82"/>'                            # a square with sharp corners
svg 06 56 56 '<circle cx="28" cy="28" r="28" fill="#2c4"/>'
svg 08 112 56 '<rect width="112" height="56" fill="#c4c"/>'                          # a wide one
sed -i 's/^Name=.*/Name=App 09 with a name that goes on for ever/' "$tmp/data/applications/app09.desktop"
sed -i 's/^Name=.*/Name=App 10 Bluetooth Manager/' "$tmp/data/applications/app10.desktop"
mkdir -p "$tmp/data/icons/hicolor/scalable/apps"
cp "$tmp/q/assets/icons/github-symbolic.svg" "$tmp/data/icons/hicolor/scalable/apps/pretend-themed.svg"
printf '[Icon Theme]\nName=Hicolor\nDirectories=scalable/apps\n[scalable/apps]\nSize=48\nType=Scalable\nMinSize=1\nMaxSize=512\n' > "$tmp/data/icons/hicolor/index.theme"
cat > "$tmp/q/shell.qml" <<'QML'
import QtQuick
import QtTest
import Quickshell
import Quickshell.Io
import "modules/island/launcher" as L
import "modules/island/launcher/services" as LS
import qs.qi.services as Qi
import "." as Here
ShellRoot {
    id: root
    property var bad: []
    readonly property var st: LS.LauncherState
    Here.Ipc { id: ipc }
    FloatingWindow { id: w; implicitWidth: 1920; implicitHeight: 1080; color: "#33586b"
        Item { id: shot; width: 1920; height: 1080; L.LauncherView { id: view; anchors.fill: parent; wanted: LS.LauncherState.shown; walls: false } }
        TestCase { id: tc; when: false } }
    function find(item, name) { if (!item) return null; if (item.objectName === name && item.visible) return item; for (var c of item.children || []) { var x = find(c, name); if (x) return x } return null }
    function all(item, re, out) { for (var c of item.children || []) { if (re.test(c.objectName) && c.visible) out.push(c); all(c, re, out) } return out }
    function is(what, a, b) { if (JSON.stringify(a) !== JSON.stringify(b)) bad.push(what + ": " + JSON.stringify(a) + ", not " + JSON.stringify(b)) }
    function cell(n) { return find(view, "launcher-app-app" + n) }
    function tile(n) { return find(cell(n), "launcher-tile") }
    function at(n) { var p = tile(n).mapToItem(view, 0, 0); return [Math.round(p.x), Math.round(p.y)] }
    function marked() { return all(view, /^launcher-chosen$/, []).map(i => i.parent.modelData.name) }
    function snap(n) { var s = Quickshell.env("SHOT"); if (s) shot.grabToImage(r => r.saveToFile(s + "/launcher-" + n + ".png")) }
    function key(k) { tc.keyClick(k) }
    FileView { id: started; path: Quickshell.env("STARTED"); printErrors: false; blockLoading: true }
    property var steps: [
        () => { is("closed", [view.shown, all(view, /^launcher-app-/, []).length], [false, 0]); st.open("apps", "") },
        () => { is("the grid", [st.matches.length, st.appPages, all(view, /^launcher-dot-/, []).length], [45, 2, 2]);
                is("the page's places", [at("02")[0] - at("01")[0] > 200, at("08")[1] === at("01")[1], at("09")[0] === at("01")[0], at("09")[1] - at("01")[1], tile("01").width], [true, true, true, 167, 80]);
                is("in the middle", Math.abs(at("01")[0] + at("08")[0] + 80 - 1920) <= 2, true);
                is("fits above the dots", at("40")[1] + 80 + 30 < find(view, "launcher-dots").y, true);
                is("nothing marked", marked(), []); is("two letters", [!!find(cell("02"), "launcher-letters"), !!find(cell("01"), "launcher-letters")], [true, false]); snap("open");
                var art = n => find(cell(n), "launcher-icon"); is("a theme's icon is never drawn in the background (it crashed the shell)", [String(art("03").source).startsWith("image://icon/"), art("03").asynchronous, art("01").asynchronous], [true, false, true]);
                var look = n => [tile(n).color.a > 0, tile(n).border.width, Math.round(art(n) ? art(n).width : 0), find(cell(n), "launcher-rounded") !== null && find(cell(n), "launcher-rounded").active];
                is("a tile behind a loose drawing, a circle, a wide one", [look("01"), look("03"), look("06"), look("08")], [[true, 1, 53, false], [true, 1, 53, false], [true, 1, 53, false], [true, 1, 53, false]]);
                is("no tile behind its own square, and it is as big as one", look("04"), [false, 0, 93, false]); is("sharp corners are rounded", [look("05").slice(0, 2), look("05")[3]], [[false, 0], true]);
                is("a wide one is not squeezed", Math.round(art("08").height), 27);
                is("a long name", [find(cell("09"), "launcher-name").width, find(cell("09"), "launcher-name").truncated], [cell("09").width - 32, true]);
                key(Qt.Key_Return); is("Enter with nothing marked", st.shown, true);
                tc.mouseWheel(view, 900, 500, 0, -120); tc.mouseWheel(view, 900, 500, 0, -120) },
        () => { is("the wheel turns the page", [st.appPage, at("41")[0], marked()], [1, 201, []]); snap("second"); tc.mouseClick(find(view, "launcher-dot-0")) },
        () => { is("a dot", [st.appPage, at("01")[0]], [0, 201]); tc.mouseDrag(view, 1000, 1000, -400, 0) },
        () => { is("a drag", [st.shown, st.appPage], [true, 1]); st.turnPage(1); is("no third page", st.appPage, 1); st.turnPage(-1); key(Qt.Key_Right); is("the first press", marked(), ["App 01"]); key(Qt.Key_Right); key(Qt.Key_Down) },
        () => { is("the arrows", marked(), ["App 10 Bluetooth Manager"]);
                var box = find(cell("10"), "launcher-chosen"), nm = find(cell("10"), "launcher-name"), b = [nm.x - box.x, box.x + box.width - nm.x - nm.width, tile("10").y - box.y, box.y + box.height - nm.y - nm.height].map(Math.round);
                is("the highlight holds the icon and the whole name", b, [16, 16, 12, 12]); is("and stays in its place", box.width <= cell("10").width, true); snap("marked"); tc.mouseClick(find(view, "launcher-search"), 10, 17); is("the search field is not outside", st.shown, true); st.open("apps", ""); key(Qt.Key_4); key(Qt.Key_3) },
        () => { is("typing", [st.query, st.matches.map(m => m.name), marked(), !!find(view, "launcher-dots")], ["43", ["App 43"], ["App 43"], false]);
                st.open("apps", ""); is("asked for again: empty", [st.query, st.matches.length], ["", 45]); key(Qt.Key_4); key(Qt.Key_3); is("and typed again", st.query, "43"); key(Qt.Key_Return) },
        () => { is("Enter closes", [st.shown, view.shown, all(view, /^launcher-app-/, []).length], [false, false, 0]); st.open("apps", ""); st.query = "zzz" },
        () => { is("no match", [!!find(view, "launcher-empty"), all(view, /^launcher-app-/, []).length], [true, 0]); st.close(); st.open("apps", "") },
        () => { is("opens afresh", [st.query, st.matches.length, st.matches[0].name, marked()], ["", 45, "App 43", []]); tc.mouseClick(tile("07")); is("a press closes", st.shown, false) },
        () => { st.open("apps", "") },
        () => { tc.mouseClick(view, 60, 500); is("a press beside closes", st.shown, false); st.open("apps", "") },
        () => { key(Qt.Key_Escape); is("Escape", st.shown, false); view.motion = 0; st.open("apps", ""); is("no movement", view.morph, 1); st.turnPage(1); is("no slide", find(view, "launcher-strip").x, -1920); st.close(); is("gone at once", view.shown, false);
                ipc.toggleSurface("SCREEN-1", "launcher"); is("Super+Space in the Mac style", [st.shown, st.pane, st.screenName], [true, "apps", "SCREEN-1"]);
                ipc.toggleSurface("SCREEN-1", "launcher"); is("again closes", st.shown, false);
                ipc.toggleSurface("SCREEN-1", "wallpaper"); is("not the wallpaper key", st.shown, false);
                Qi.LauncherState.openApplications(); is("the dock's icon", [st.shown, st.pane, Qi.LauncherState.pendingAction], [true, "apps", ""]); st.close() },
        () => { started.reload(); is("what was started", started.text().trim().split("\n"), ["43", "07"]) }
    ]
    property int step: 0
    // the next step comes when nothing has moved for four looks in a row, or after five seconds
    function look(i) { return !i ? "" : [i.x, i.width, i.opacity, i.scale, i.visible].join() + "(" + Array.from(i.children || []).map(look).join(";") + ")" }
    property string seen: ""
    property int still: 0
    property int looks: 0
    Timer { interval: 90; repeat: true; running: true; onTriggered: {
        var now = root.look(view); root.still = now === root.seen ? root.still + 1 : 0; root.seen = now
        if (++root.looks < 55 && root.still < 4) return
        root.looks = 0; root.still = 0
        if (root.step < root.steps.length) { try { root.steps[root.step]() } catch (e) { root.bad.push("step " + root.step + ": " + e) } root.step++ }
        else { console.log(root.bad.length ? "LAUNCHER FAIL " + root.bad.join(" | ") : "LAUNCHER PASS"); Qt.quit() } } }
}
QML
out="$(XDG_STATE_HOME="$tmp/state" XDG_CACHE_HOME="$tmp/cache" XDG_DATA_DIRS="$tmp/data" STARTED="$tmp/started" SHOT="${SHOT:-}" \
    QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=rhi QSG_RHI_BACKEND=opengl QT_OPENGL=es2 timeout 50 quickshell -p "$tmp/q/shell.qml" 2>&1 | sed -E 's/\x1b\[[0-9;]*m//g')"
bad="$(printf '%s\n' "$out" | grep -E 'launcher/.*(ReferenceError|TypeError|Cannot|Unable|unavailable)|is not a type|caused by' | head -8)"
printf '%s\n' "$out" | grep -oE 'LAUNCHER (PASS|FAIL.*)'
[ -n "$bad" ] && { printf '%s\n' "$bad"; exit 1; }
printf '%s\n' "$out" | grep -q 'LAUNCHER PASS' || { [ -n "${VERBOSE:-}" ] && printf '%s\n' "$out" | tail -20; exit 1; }
