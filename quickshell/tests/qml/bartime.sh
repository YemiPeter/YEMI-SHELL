#!/usr/bin/env bash
# The date and time are on the bar's right side or on the island, never both (owner, 2026-12-28; Flags.islandShowsTime).
#  - bar has them: no closed-island face, in any design, draws a clock, and each still draws the rest of itself;
#  - island has them: the clocks are back and the bar's date is gone;
#  - the bar's right side holds the controls button, the bell (barbell.sh; not there with nothing to say) and, at the far right, the date; on the left are the open apps
#    (barapps.sh); a click on the date closes the controls and opens the board (barboard.sh), not the island;
#  - the Settings switch moves them both ways and picks the clock with the day;
#  - on their page in Settings a tap changes the bar, and the fonts show for "No pill" only;
#  - the date alone, the clock alone, neither and both, in every design.
# How the page is reached (Settings → Menu Bar → Date and time): barpage.sh.
# Real bar and faces, throwaway home. SHOT=<dir> saves pictures.
#   bash quickshell/tests/qml/bartime.sh        exit 0 = pass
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
import "qi/yemi/settingspages" as SP
import "qi/yemi/settingspages/islanddesigns.js" as D
import "modules/island/services" as IslandSvc
import "services" as Svc
import "tests/qml/fakes" as Fakes
import "singletons" as S
ShellRoot {
    id: root
    property var bad: []
    property string asked: ""
    Fakes.BarStandIns { id: model }
    Connections { target: IslandSvc.IslandState; function onToggleRequested(tab) { root.asked = tab } }
    FloatingWindow {
        id: w; implicitWidth: 900; implicitHeight: 1570; color: "#0b0c0e"
        Rectangle { id: shot; width: 900; height: 1570; color: "#175a7a"
            Item { width: 900; height: 44; YemiBar.Bar { id: bar; hostWindow: w; model: model; apps: QtObject { property var apps: [] } } }
            SP.DateTimeCard { id: card; x: 20; y: 50; width: 486 }
            SP.BarDateTimeCards { id: page; x: 20; y: 160; width: 486; topbar: ShellConfig.options.topbar }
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
        if (c.implicitWidth < 80 || c.implicitWidth > 220 || c.implicitHeight !== 36) bad.push(key + " is " + c.implicitWidth + "x" + c.implicitHeight);
        if (find(bar, "menubar-date").width < c.implicitWidth - 1) bad.push(key + " is wider than its place on the bar");
        if (!find(page, "barDesign-" + key).on) bad.push(key + " is not marked in Settings");
        if (find(page, "barFonts").visible !== (key === "plain")) bad.push("fonts with " + key);
    }
    // the pills behind the date and time: as high as the controls button, on the same line, what they hold in their middle
    function pills(item) { if (!item || !item.visible) return []; var o = item.objectName === "barPill" ? [item] : []; for (var c of item.children || []) o = o.concat(pills(c)); return o }
    function checkPills(key) {
        var b = find(bar, "bar-controls"), at = b.mapToItem(bar, 0, 0).y, l = pills(find(bar, "barClock-" + key));
        if (l.length !== (key === "plain" ? 0 : key === "split" ? 2 : 1)) bad.push(key + " has " + l.length + " pills");
        for (var p of l) { if (p.height !== b.height || p.radius !== b.height / 2 || p.mapToItem(bar, 0, 0).y !== at) bad.push(key + ": a pill of " + p.height + " at " + p.mapToItem(bar, 0, 0).y + ", the controls " + b.height + " at " + at);
            for (var c of p.children[0].children) if (c.visible && Math.abs(c.y + c.height / 2 - p.height / 2) > 1) bad.push(key + ": not in the middle of its pill: " + (c.y + c.height / 2)) }
    }
    // the date alone, the clock alone, neither, and both again; each checked a moment after it was set
    property real wide: 0
    property real alone: 0
    function show(date, time) { ShellConfig.options.topbar.clockTextVisible = date; ShellConfig.options.topbar.clockVisible = time }
    function halves(key) {
        var c = () => find(bar, "barClock-" + key), d = find(bar, "menubar-date"), now = new Date();
        var day = now.toLocaleString(Qt.locale("en_US"), "ddd d").replace(/\s/g, "");
        function check(who, date, time) {
            var t = words(c()), w = c().implicitWidth;
            if (!d.visible || t.indexOf(day) >= 0 !== date || /:/.test(t) !== time || w < 20 || (date && time ? w !== wide : w >= wide - 20)) bad.push(key + ", " + who + ": '" + t + "' " + w + " of " + wide);
            if (time && !date && key === "split" && alone + w + 5 !== wide) bad.push("an empty pill: " + alone + " and " + w + " of " + wide);
            alone = w;
        }
        return [() => { wide = c().implicitWidth; show(true, false) }, () => { check("date alone", true, false); snap("date-" + key); }, () => show(false, true), () => { check("clock alone", false, true); show(false, false) },
                () => { if (d.visible) bad.push(key + ": something is left with both off"); show(true, true) }, () => check("both again", true, true)];
    }
    function snap(n) { var s = Quickshell.env("SHOT"); if (s) shot.grabToImage(r => r.saveToFile(s + "/" + n + ".png")) }
    function each(f) { for (var c of faces.children) if (c.sample) f(c.sample, c.modelData.join(" ")) }
    Component.onCompleted: Svc.PowerAlerts.fake(64, 0)      // not this computer's own battery: with a low one the controls button speaks here
    property int step: 0
    property var steps: [
        () => { each((s, who) => root.setTime(s, true)); if (S.Flags.barStyle !== "mac") bad.push("not the Mac style: " + S.Flags.barStyle) },
        () => { var n = 0; each((s, who) => { if (clocks(s)) n++; if (who.startsWith("clock") && who !== "clock tiles" && !clocks(s)) bad.push("no clock when the island has the time: " + who) });
                if (n < 12) bad.push("only " + n + " faces show a clock when the island has the time");
                each((s, who) => root.setTime(s, false)) },
        () => { each((s, who) => { if (clocks(s)) bad.push("still a clock: " + who); });
                var d = find(bar, "menubar-date");
                if (!d || !d.visible) bad.push("the bar has no date");
                else { Svc.BarControls.open("", ""); tc.mouseClick(d); if (asked !== "" || !Svc.BarControls.board) bad.push("click: no board, asked '" + asked + "'");
                       if (Svc.BarControls.controls) bad.push("the date leaves the controls open"); Svc.BarControls.close();
                       var gap = bar.width - d.mapToItem(bar, d.width, 0).x; if (gap !== 12) bad.push("the date is not at the far right: " + gap);
                       var pair = d.parent, row = pair.parent; if (bar.children.length !== 2 || bar.children[0].objectName !== "bar-apps" || row.objectName !== "bar-right" || row.children.length !== 2 || pair.children.length !== 2 || find(bar, "bar-bell").visible) bad.push("the bar holds more than the controls, the bell and the date: " + row.children.length + ", " + pair.children.length);
                       if (words(bar).replace(/\u{f140b}/gu, "") !== "82" + words(d)) bad.push("the bar says " + words(bar)) }     // (the number in the battery, without the charging bolt)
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
        () => tc.mouseClick(find(page, "barDesign-" + k)), () => { checkDesign(k); checkPills(k); snap("design-" + k) }, ...halves(k)]))).concat([
        () => tc.mouseClick(find(page, "barDesign-plain")),
        () => { if (find(bar, "barTimePlain").font.family !== "Space Grotesk") bad.push("first font is not the default"); tc.mouseClick(find(page, "barFont-oxanium")) },
        () => { if (find(bar, "barTimePlain").font.family !== "Oxanium" || find(bar, "barDayPlain").font.family !== "Oxanium") bad.push("the font pick did not reach the bar");
                find(card, "islandTime").toggled(true) },
        () => { if (!find(page, "onIslandNote").visible) bad.push("the page does not say the island has the time"); find(card, "islandTime").toggled(false) },
        () => { if (find(page, "onIslandNote").visible) bad.push("the note stays") }
    ])
    Timer { interval: 200; repeat: true; running: true; onTriggered: {
        if (root.step < root.steps.length) { try { root.steps[root.step]() } catch (e) { root.bad.push("step " + root.step + ": " + e) } root.step++ }
        else { console.log(root.bad.length ? "BARTIME FAIL " + root.bad.join(" | ") : "BARTIME PASS"); Qt.quit() } } }
}
QML
out="$(HOME="$tmp/home" XDG_CONFIG_HOME="$tmp/home/.config" XDG_STATE_HOME="$tmp/state" XDG_CACHE_HOME="$tmp/cache" \
    QML_IMPORT_PATH="$plugin" QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=rhi QSG_RHI_BACKEND=opengl QT_OPENGL=es2 \
    timeout 60 quickshell -p "$tmp/q/shell.qml" 2>&1)"
fail=0
printf '%s\n' "$out" | grep -q "BARTIME PASS" || { printf '%s\n' "$out" | tail -30; fail=1; }
# rosa's pill hands the rule to every face that has a clock
pill="$qs_root/qi/rosa/overlays/IslandPill.qml"
a="$(grep -c '^                now: tick.date$' "$pill")"; b="$(grep -c 'showTime: QsSingletons.Flags.islandShowsTime' "$pill")"
[ "$a" = "$b" ] && [ "$a" -ge 12 ] || { echo "faces with a clock: $a, told about the rule: $b"; fail=1; }
grep -q 'YemiCards.DateTimeCard' "$qs_root/qi/ui/settings/pages/RosaPage.qml" || { echo "Settings does not show the card"; fail=1; }
# the owner, 2026-12-28: the old bar is stripped; its files are in attic/old-bar and nothing in the shell refers to it
attic="$qs_root/attic/old-bar/qi"
[ -f "$attic/ui/topbar/TopBar.qml" ] && [ -f "$attic/ui/topbar/menubar/MenuBar.qml" ] || { echo "the old bar is not in the attic"; fail=1; }
while read -r f; do [ -e "$qs_root/qi/${f#./}" ] && { echo "old bar file is back: $f"; fail=1; }; done < <(cd "$attic" && find . -type f)
used="$(grep -rnE "attic/|[^A-Za-z](StatusArea|TopBar|MenuBar|StatusSubMenuWindow|BarQuickPanel|TopBarPage|AppleMenuWindow|AboutWindow|LogoSettings|CC(Wifi|Bluetooth)Panel|EthernetPanel|BatteryPanel|VolumePanel|MenuCoordinator|NativeAppMenus) *[{.]|options\.topbar\.(show|logo|battery|volume|tray|clockBadge|clockFormat)|barQuick" \
    "$qs_root"/{qi,modules,services,singletons,look} "$qs_root/shell.qml" "$qs_root/qi-settings.qml" --include='*.qml' --include='*.js' | grep -vE '\.(qml|js):[0-9]+: *//|// .*attic/old-bar')"
[ -z "$used" ] || { echo "still refers to the old bar:"; echo "$used" | cut -c1-200; fail=1; }
grep -q "YemiBar.Bar {" "$qs_root/qi/yemi/YemiShellRoot.qml" || { echo "the Mac style has no bar"; fail=1; }
[ "$fail" = 0 ] && echo "bartime: ok"
exit "$fail"
