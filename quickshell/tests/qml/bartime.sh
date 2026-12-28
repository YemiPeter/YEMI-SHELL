#!/usr/bin/env bash
# The date and time are on the bar's right side or on the island, never both (owner, 2026-12-28; Flags.islandShowsTime).
#  - bar has them: no closed-island face, in any design, draws a clock, and each still draws the rest of itself;
#  - island has them: the clocks are back and the bar's date is gone;
#  - a click on the bar's date asks the island for its Calendar card, and never opens the notification centre, right click included;
#  - the Settings switch moves them both ways and picks the clock with the day;
#  - the bar page has one row that opens the designs' own page (no pictures there); on that page a tap changes the bar,
#    and the fonts show for "No pill" only;
#  - in the real Settings app the row's page opens under Menu Bar and Back returns there; the Dynamic Island page keeps only the switch.
# Real bar and faces, throwaway home. SHOT=<dir> saves pictures.
#   bash quickshell/tests/qml/bartime.sh        exit 0 = pass
set -u
here="$(cd "$(dirname "$0")" && pwd)"
qs_root="$(cd "$here/../.." && pwd)"
tmp="$(mktemp -d)"
plugin="${XDG_DATA_HOME:-$HOME/.local/share}/yemi-shell/lib/qt-6/qml"   # before HOME is a throwaway
trap 'rm -rf "${tmp:?}"' EXIT
mkdir -p "$tmp/q" "$tmp/home" "$tmp/state/quickshell"
cp -a "$qs_root/." "$tmp/q/"
# off-screen there are no panel windows: the tray, the device list and the sharing light (their menus are) are stand-ins
printf 'import QtQuick\nItem { property var hostWindow; property real maxWidth }\n' > "$tmp/q/qi/ui/topbar/statusarea/systemtray/SystemTray.qml"
printf 'import QtQuick\nItem { }\n' > "$tmp/q/qi/ui/topbar/statusarea/systemtray/BTDeviceTray.qml"
printf 'import QtQuick\nItem { property var hostWindow }\n' > "$tmp/q/qi/ui/topbar/statusarea/ScreenSharingIndicator.qml"
echo '{"barStyle":"quickintosh","schemaVersion":1}' > "$tmp/state/quickshell/flags.json"
cat > "$tmp/q/shell.qml" <<'QML'
import QtQuick
import QtTest
import Quickshell
import qs.qi.ui.topbar.statusarea
import qs.qi.services
import "qi/yemi/settingspages" as SP
import "qi/yemi/settingspages/islanddesigns.js" as D
import "modules/island/services" as IslandSvc
import "singletons" as S
ShellRoot {
    id: root
    property var bad: []
    property string asked: ""
    property int notif: 0
    property string opened: ""
    Connections { target: IslandSvc.IslandState; function onToggleRequested(tab) { root.asked = tab } }
    FloatingWindow {
        id: w; implicitWidth: 900; implicitHeight: 1570; color: "#0b0c0e"
        Rectangle { id: shot; width: 900; height: 1570; color: "#175a7a"
            StatusArea { id: bar; x: 200; y: 4; hostWindow: w; barWidth: 900; onToggleNotifCenter: root.notif++ }
            SP.DateTimeCard { id: card; x: 20; y: 50; width: 486 }
            SP.BarButtonsCard { id: buttons; x: 20; y: 160; width: 486; onOpenPage: page => root.opened = page }
            SP.BarDateTimeCards { id: page; x: 20; y: 260; width: 486 }
            Grid { id: faces; x: 20; y: 825; columns: 4; spacing: 8
                Repeater { model: { var o = []; for (var r of D.ROWS) if (r.kind !== "notif") for (var d of r.designs) o.push([r.kind, d[0]]); return o }
                    Item { id: cell; required property var modelData; width: 210; height: 40
                        SP.FaceSample { id: fs; kind: cell.modelData[0]; look: cell.modelData[1] }
                        property alias sample: fs } } }
        }
        TestCase { id: tc; when: false }
    }
    // the sample faces are Settings pictures and always show their clock: turn it off here as the island does
    function setTime(item, on) { if (!item) return; if (item.showTime !== undefined) item.showTime = on; for (var c of item.children || []) setTime(c, on) }
    function clocks(item) {     // visible texts that are the sample's 14:32
        if (!item || !item.visible) return 0;
        var n = item.text !== undefined && /^(14|32|14:32|2:32)$/.test(String(item.text)) ? 1 : 0;
        for (var c of item.children || []) n += clocks(c);
        return n;
    }
    function drawn(item) {
        if (!item || !item.visible) return 0;
        var n = item.text !== undefined && String(item.text) !== "" ? 1 : 0;
        for (var c of item.children || []) n += drawn(c);
        return n;
    }
    function find(item, name) { if (!item) return null; if (item.objectName === name) return item; for (var c of item.children || []) { var x = find(c, name); if (x) return x } return null }
    // every text the user can see under an item, joined, without spaces
    function words(item) { if (!item || !item.visible) return ""; var t = item.text !== undefined ? String(item.text) : ""; for (var c of item.children || []) t += words(c); return t.replace(/\s/g, "") }
    property var designs: ["tiles", "light", "badge", "split", "plain", "twotone"]
    property var widths: ({})
    function checkDesign(key) {
        var c = find(bar, "barClock-" + key), t = words(c), now = new Date();
        if (!c) { bad.push("the bar does not show the design " + key); return }
        var min = Qt.formatTime(now, "mm"), day = now.toLocaleString(Qt.locale("en_US"), "ddd d").replace(/\s/g, "");
        if (t.indexOf(day) < 0 || t.indexOf(min) < 0 || (t.match(/:/g) || []).length !== 1) bad.push(key + " shows '" + t + "'");
        if (c.implicitWidth < 80 || c.implicitWidth > 220 || c.implicitHeight > 28) bad.push(key + " is " + c.implicitWidth + "x" + c.implicitHeight);
        if (c.parent.width < c.implicitWidth - 1) bad.push(key + " is wider than its place on the bar");
        if (find(find(buttons, "barDesignLink"), "linkValue").text !== find(page, "barDesign-" + key).modelData.label) bad.push("the row does not name " + key);
        if (!find(page, "barDesign-" + key).on) bad.push(key + " is not marked in Settings");
        if (find(page, "barFonts").visible !== (key === "plain")) bad.push("fonts with " + key);
    }
    function snap(n) { var s = Quickshell.env("SHOT"); if (s) shot.grabToImage(r => r.saveToFile(s + "/" + n + ".png")) }
    function each(f) { for (var c of faces.children) if (c.sample) f(c.sample, c.modelData.join(" ")) }
    property int step: 0
    property var steps: [
        () => { each((s, who) => root.setTime(s, true)); if (S.Flags.barStyle !== "quickintosh") bad.push("not the Mac style: " + S.Flags.barStyle) },
        () => { var n = 0; each((s, who) => { if (clocks(s)) n++; if (who.startsWith("clock") && who !== "clock tiles" && !clocks(s)) bad.push("no clock when the island has the time: " + who) });
                if (n < 12) bad.push("only " + n + " faces show a clock when the island has the time");
                each((s, who) => root.setTime(s, false)) },
        () => { each((s, who) => { if (clocks(s)) bad.push("still a clock: " + who); });
                var d = find(bar, "menubar-date");
                if (!d || !d.visible) bad.push("the bar has no date");
                else { tc.mouseClick(d); if (asked !== "calendar" || notif) bad.push("click: asked '" + asked + "', notif " + notif);
                       tc.mouseClick(d, d.width / 2, d.height / 2, Qt.RightButton); if (notif) bad.push("a right click opened the notification centre") }
                if (find(card, "islandTime").checked) bad.push("the switch starts on");
                snap("bar-has-time") },
        () => find(card, "islandTime").toggled(true),
        () => { if (!S.Flags.islandShowsTime || S.Flags.islandRestClock !== "day") bad.push("the switch did not move them to the island");
                if (find(bar, "menubar-date").visible) bad.push("the bar still shows the date");
                if (!find(card, "islandTime").checked) bad.push("the switch is not on");
                each((s, who) => root.setTime(s, true)) },
        () => snap("island-has-time"),
        () => { ShellConfig.options.topbar.notchVisible = false },
        () => { if (!find(bar, "menubar-date").visible) bad.push("island hidden: the date is nowhere");
                ShellConfig.options.topbar.notchVisible = true; S.Flags.islandRestClock = "off" },
        () => { if (!find(bar, "menubar-date").visible) bad.push("resting clock off: the date is nowhere");
                S.Flags.islandRestClock = "twotone"; find(card, "islandTime").toggled(false) },
        () => { if (!find(bar, "menubar-date").visible || S.Flags.islandShowsTime) bad.push("the switch did not bring them back");
                if (!find(page, "barDesign-twotone").on) bad.push("design 1 is not the default") }
    ].concat([].concat.apply([], designs.map(k => [
        () => tc.mouseClick(find(page, "barDesign-" + k)), () => { checkDesign(k); snap("design-" + k) }]))).concat([
        () => tc.mouseClick(find(page, "barDesign-plain")),
        () => { if (find(bar, "barTimePlain").font.family !== "Space Grotesk") bad.push("first font is not the default"); tc.mouseClick(find(page, "barFont-oxanium")) },
        () => { if (find(bar, "barTimePlain").font.family !== "Oxanium" || find(bar, "barDayPlain").font.family !== "Oxanium") bad.push("the font pick did not reach the bar");
                find(card, "islandTime").toggled(true) },
        () => { if (find(find(buttons, "barDesignLink"), "linkValue").text !== "On the island") bad.push("the row does not say the island has the time");
                if (!find(page, "onIslandNote").visible) bad.push("the page does not say the island has the time"); find(card, "islandTime").toggled(false) },
        () => { if (find(buttons, "barDesign-plain")) bad.push("pictures on the bar page"); if (find(card, "barDesignLink")) bad.push("the row is back on the island page"); if (find(page, "onIslandNote").visible) bad.push("the note stays");
                tc.mouseClick(find(buttons, "barDesignLink")) },
        () => { if (opened !== "bar-datetime") bad.push("the row did not open the page") }
    ])
    Timer { interval: 450; repeat: true; running: true; onTriggered: {
        if (root.step < root.steps.length) { try { root.steps[root.step]() } catch (e) { root.bad.push("step " + root.step + ": " + e) } root.step++ }
        else { console.log(root.bad.length ? "BARTIME FAIL " + root.bad.join(" | ") : "BARTIME PASS"); Qt.quit() } } }
}
QML
out="$(HOME="$tmp/home" XDG_CONFIG_HOME="$tmp/home/.config" XDG_STATE_HOME="$tmp/state" XDG_CACHE_HOME="$tmp/cache" \
    QML_IMPORT_PATH="$plugin" QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=rhi QSG_RHI_BACKEND=opengl QT_OPENGL=es2 \
    timeout 60 quickshell -p "$tmp/q/shell.qml" 2>&1)"
fail=0
printf '%s\n' "$out" | grep -q "BARTIME PASS" || { printf '%s\n' "$out" | tail -30; fail=1; }
# the real Settings app: the page opens under Menu Bar, and Back returns there
if [ -n "${SHOT:-}" ]; then   # pictures: a way to grab the page, in the copy only
    python3 - "$tmp/q/qi/settingsapp/SettingsWindow.qml" <<'PY'
import sys
p = sys.argv[1]; s = open(p).read(); a = "  function navigate(page:string):void{window.navigate(page)}\n"; assert s.count(a) == 1
open(p, "w").write(s.replace(a, a + "  function shot(path:string):void{loader.item.grabToImage(r=>r.saveToFile(path))}\n"))
PY
fi
app="$tmp/q/qi-settings.qml"
(cd "$tmp/q" && HOME="$tmp/home" XDG_CONFIG_HOME="$tmp/home/.config" XDG_STATE_HOME="$tmp/state" XDG_CACHE_HOME="$tmp/cache" QML_IMPORT_PATH="$plugin" \
    QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=rhi QSG_RHI_BACKEND=opengl QT_OPENGL=es2 timeout 50 quickshell -p "$app" > "$tmp/app.log" 2>&1) & app_pid=$!
ask() { quickshell -p "$app" ipc call settingsWindow "$@" 2>/dev/null; }
at() { ask state | python3 -c 'import json,sys; s=json.load(sys.stdin); sys.exit(0 if s["page"]==sys.argv[1] and s["loaded"] and not s["loadError"] else 1)' "$1" 2>/dev/null; }
wait_at() { for _ in $(seq 1 40); do at "$1" && return 0; sleep 0.25; done; echo "Settings is not on $1: $(ask state | cut -c1-200)"; fail=1; }
wait_at island; ask navigate menubar; wait_at menubar; [ -n "${SHOT:-}" ] && { sleep 1; ask shot "$SHOT/settings-main.png"; }
ask navigate bar-datetime; wait_at bar-datetime; [ -n "${SHOT:-}" ] && { sleep 1; ask shot "$SHOT/settings-page.png"; sleep 1; }
ask menu back; wait_at menubar
quickshell -p "$app" kill >/dev/null 2>&1; wait "$app_pid" 2>/dev/null
sed -E 's/\x1b\[[0-9;]*m//g' "$tmp/app.log" | grep -E "(BarDateTime|DateTimeCard|LinkRow|GeneralCard|BarClock).*(rror|not a|annot|unavailable|loop)" && fail=1
grep -q 'onOpenPage: page => root.navigate(page)' "$qs_root/qi/ui/settings/pages/TopBarPage.qml" || { echo "the row leads nowhere"; fail=1; }
# rosa's pill hands the rule to every face that has a clock
pill="$qs_root/qi/rosa/overlays/IslandPill.qml"
a="$(grep -c '^                now: tick.date$' "$pill")"; b="$(grep -c 'showTime: QsSingletons.Flags.islandShowsTime' "$pill")"
[ "$a" = "$b" ] && [ "$a" -ge 12 ] || { echo "faces with a clock: $a, told about the rule: $b"; fail=1; }
grep -q 'YemiCards.DateTimeCard' "$qs_root/qi/ui/settings/pages/RosaPage.qml" || { echo "Settings does not show the card"; fail=1; }
# no assistant (question mark) button on the bar, and no switch for it (owner, 2026-12-28)
# the owner, 2026-12-28: no Control Center; the menus of the bar's Wi-Fi, Bluetooth and wired icons stay
grep -rlE "controlcenter-menubar|toggleCC|ccOpened|ControlCatalog\.|options\.controlCenter|\"id\": \"controlcenter\"" "$qs_root/qi" --include='*.qml' --include='*.json' && { echo "the Control Center is back"; fail=1; }
ls "$qs_root"/qi/ui/topbar/statusarea/controlcenter/*.qml 2>/dev/null && { echo "the Control Center's files are back"; fail=1; }
for f in CCWifiPanel CCBluetoothPanel EthernetPanel; do
    grep -q "$f {" "$qs_root/qi/yemi/QuickintoshRoot.qml" && [ -f "$qs_root/qi/ui/topbar/statusarea/controlcenter/panels/$f.qml" ] || { echo "the bar lost its $f"; fail=1; }
done
grep -lE "assistant-menubar|topbar\.showAI" "$qs_root/qi/ui/topbar/statusarea/StatusArea.qml" "$qs_root/qi/ui/settings/pages/TopBarPage.qml" && { echo "the assistant button or its switch is back"; fail=1; }
[ "$fail" = 0 ] && echo "bartime: ok"
exit "$fail"
