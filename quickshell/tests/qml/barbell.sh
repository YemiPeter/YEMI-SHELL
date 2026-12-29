#!/usr/bin/env bash
# The bell beside the date (owner, 2026-12-28; docs/BAR.md, step 3; qi/yemi/bar/BarBell.qml, bell.js, qi/services/Waiting.qml), on the real bar with
# the shell's real notification list and rosa's real island, and pretend notifications (no sound, nothing is sent or opened).
#  - no messages, no bell; the first one brings it up 3 px left of the date's pill, and the date stays where it is;
#  - it rings in the very moment the island opens its preview; the number goes 1, 2, 3; ten and 99+ fit;
#  - Do not disturb and a muted app: it counts and does not ring; one that is let through rings; unimportant ones do not count;
#  - answering, opening or closing the preview, or opening the list, reads them: the number goes down, at none the bell leaves;
#  - a press asks the island for its notifications; the island's own symbol stays away on the Mac style and is as before used alone;
#  - without movement it is there or not and never swings; nor behind the overview; without the date it stands at the far right.
# Throwaway home. SHOT=<dir> saves pictures.
#   bash quickshell/tests/qml/barbell.sh        exit 0 = pass
set -u
here="$(cd "$(dirname "$0")" && pwd)"
qs_root="$(cd "$here/../.." && pwd)"
tmp="$(mktemp -d)"
plugin="${XDG_DATA_HOME:-$HOME/.local/share}/yemi-shell/lib/qt-6/qml"
. "$(dirname "$0")/throwaway-home.inc"
trap 'rm -rf "${tmp:?}"' EXIT
mkdir -p "$tmp/q" "$tmp/home" "$tmp/state/quickshell"
cp -a "$qs_root/." "$tmp/q/"
# the island's own window needs a real desktop: the copy goes without it, all of its logic stays; and no test makes a sound
python3 -I - "$tmp/q" <<'PY'
import sys
q = sys.argv[1]
f = q + "/qi/rosa/overlays/Island.qml"; s = open(f).read(); a = s.rindex("    Variants {\n        model: Quickshell.screens"); assert "IslandWindow" in s[a:]
open(f, "w").write(s[:a] + "}\n")
f = q + "/qi/ui/topbar/statusarea/notifcenter/NotifService.qml"; s = open(f).read(); assert s.count("NotificationAudio.play(false") == 1
open(f, "w").write(s.replace("NotificationAudio.play(false", "(() => {})(false"))
PY
echo '{"barStyle":"mac","schemaVersion":1}' > "$tmp/state/quickshell/flags.json"
cat > "$tmp/q/shell.qml" <<'QML'
import QtQuick
import QtTest
import Quickshell
import qs.qi.services
import qs.qi.ui.topbar.statusarea.notifcenter
import qs.qi.rosa.overlays as Rosa
import "qi/yemi/bar" as YemiBar
import "qi/yemi/bar/bell.js" as B
import "qi/yemi/notchnotifpop" as Pop
import "modules/island/services" as IslandSvc
import "services" as Svc
import "tests/qml/fakes" as Fakes
import "singletons"
ShellRoot {
    id: root
    property var bad: []
    property string asked: ""
    Fakes.BarStandIns { id: m }
    Rosa.Island { id: hub }
    Connections { target: IslandSvc.IslandState; function onToggleRequested(tab) { root.asked = tab } }
    FloatingWindow {
        id: w; implicitWidth: 1000; implicitHeight: 420; color: "#33586b"
        Rectangle { id: shot; width: 1000; height: 420; color: "#33586b"
            Rectangle { y: 60; width: 1000; height: 60; color: "#dfe6ea" }
            Item { width: 1000; height: 44; YemiBar.Bar { id: bar; hostWindow: w; model: m; apps: QtObject { property var apps: [] } } }
            Row { x: 20; y: 66; spacing: 12
                YemiBar.BarBell { id: still; moving: false; backed: true; barInk: "#e8e8ec" }
                YemiBar.BarBell { id: pale; moving: false; backed: true; mode: "dark"; barInk: "#17171a"; count: 12 }
                YemiBar.BarBell { id: bare; moving: false; backed: false; mode: "dark"; barInk: "#17171a"; count: 3 } }
            Pop.NotifPop { id: pop; x: 20; y: 140; width: wantW; height: wantH; notifApp: "Chat"; notifSummary: "Ada" }
        }
        TestCase { id: tc; when: false }
    }
    Component { id: note
        QtObject { property int id: 0; property string appName: ""; property string appIcon: ""; property string desktopEntry: ""; property string summary: ""; property string body: "Hi"; property string image: ""
            property int urgency: 1; property var hints: ({}); property var actions: []; property bool hasInlineReply: true; property string inlineReplyPlaceholder: ""; property bool tracked: false
            signal closed(int reason)
            property string sent: ""
            function dismiss() { if (tracked) { tracked = false; closed(2) } }
            function expire() { if (tracked) { tracked = false; closed(1) } }
            function sendInlineReply(t) { sent = t; dismiss() } } }     // as a real one: answered, it closes
    property int ids: 0
    function come(app, who, more) { const n = note.createObject(root, Object.assign({ id: ++ids, appName: app, summary: who }, more || {})); NotifService.receive(n); return n }
    function find(item, name) { if (!item) return null; if (item.objectName === name) return item; for (var c of item.children || []) { var x = find(c, name); if (x) return x } return null }
    readonly property var bell: find(bar, "bar-bell")
    readonly property var date: find(bar, "menubar-date")
    function part(n) { return find(bell, n) }
    function is(what, a, b) { var x = Array.isArray(a) ? a.join(", ") : a, y = Array.isArray(b) ? b.join(", ") : b; if (x !== y) bad.push(what + ": " + x + ", not " + y) }
    function at(item) { return Math.round(item.mapToItem(shot, 0, 0).x * 10) / 10 }
    function number(what, n) { is(what, [bell.count, part("bellNumber").text], [n, n > 99 ? "99+" : String(n)]) }
    function snap(n) { var s = Quickshell.env("SHOT"); if (s) shot.grabToImage(r => r.saveToFile(s + "/bell-" + n + ".png")) }
    function apart() { return Math.round((at(date) - at(find(bar, "bar-controls"))) * 10) / 10 }      // (the date's own width changes at midnight)
    property int rung: 0
    Connections { target: Waiting; function onRang() { root.rung++ } }
    property var film: []
    property real close: 99                   // how near the bell's pill came to the date's, at any time
    Timer { interval: 16; repeat: true; running: true; onTriggered: if (root.bell) { var pill = find(root.date, "barPill"); if (pill && root.bell.visible && root.date.visible) root.close = Math.min(root.close, root.bell.width + pill.mapToItem(root.date, 0, 0).x - part("bellPill").mapToItem(root.bell, part("bellPill").width, 0).x); root.film.push([root.bell.angle, root.bell.width, root.bell.ms > 0, root.part("bellPicture").scale]) } }
    function quiet(what) { is(what, [rung, film.some(f => f[2])], [0, false]) }
    property real dateAt: 0
    property real keyAt: 0
    property var ada: null
    // [how long to wait first, what then]
    property var steps: [
        [100, () => { Svc.PowerAlerts.fake(64, 0) }],        // not this computer's own battery: the controls button would speak and grow
        [4200, () => { while (Svc.BarSpeech.list.length) Svc.BarSpeech.next(); ShellConfig.options.topbar.islandProvider = "rosa"; NotifService.dndEnabled = false }],
        [1200, () => { hub.dismiss(); NotifService.markRead() }],
        [900, () => { dateAt = at(date) + date.width; keyAt = apart(); is("nothing: no bell", [bell.visible, bell.width, bell.runs], [false, 0, false]); is("used beside the bar", hub.kind, "clock"); film = []; rung = 0;
                ada = come("Chat", "Ada"); is("in the very moment of the preview", [hub.kind, rung, bell.runs, bell.count], ["notif", 1, true, 1]) }],
        [420, () => { snap("ring") }],
        [1700, () => { number("one", 1); is("the bell is there and still", [bell.visible, bell.angle, bell.runs, part("bellPicture").scale], [true, 0, false, 1]); is("the date stays", at(date) + date.width, dateAt);
                var pill = find(date, "barPill"), mine = part("bellPill"); is("3 px from the date", Math.round((at(pill) - at(mine) - mine.width) * 10) / 10, 3); is("on one line with it", [mine.height, mine.mapToItem(shot, 0, 0).y], [pill.height, pill.mapToItem(shot, 0, 0).y]);
                is("the controls make room", apart() - keyAt, 36 + 3 - 8);
                var a = film.map(f => f[0]); if (Math.max(...a) < 12 || Math.min(...a) > -8) bad.push("it does not swing: " + Math.min(...a) + " to " + Math.max(...a)); if (Math.max(...film.map(f => f[3])) < 1.1) bad.push("it does not spring");
                is("to a screen reader", bell.Accessible.name, "1 new notification"); snap("one"); film = []; come("Chat", "Ada", { body: "Are you there?" }); is("it rings again", rung, 2) }],
        [120, () => { come("Mail", "Report"); is("the island goes on to the next", hub.notifSummary, "Report") }],
        [1900, () => { number("one, two, three", 3); is("still again", bell.runs, false); snap("three"); film = []; rung = 0;
                // unimportant ones; Do not disturb; one that is let through; a muted app
                come("Player", "Next song", { urgency: 0 }); come("Player", "Next song", { hints: { transient: true } }); number("the unimportant ones do not count", 3); quiet("nor ring"); hub.dismiss(); number("nor when their preview has closed", 3); NotifService.dndEnabled = true; come("Mail", "Weekly") }],
        [500, () => { number("Do not disturb: it counts", 4); quiet("Do not disturb"); is("and the island shows no message", hub.kind === "notif", false); SettingsPreferences.focus.allowCritical = true; come("Alarm", "Smoke", { urgency: 2 }); is("one that is let through", [rung, bell.count], [1, 5]) }],
        [400, () => { NotifService.dndEnabled = false; hub.dismiss(); rung = 0 }],
        [1500, () => { film = []; SettingsPreferences.rule("Game", "mutedUntil", Date.now() + 60000); come("Game", "Daily") }],
        [400, () => { number("a muted app counts", 6); quiet("a muted app"); 
                // the preview is answered: all of Ada's are read, although the answer closes it
                pop.live = ada; ada.tracked = true; find(pop, "popReply").text = "Yes"; find(pop, "popFront").send(); is("answered", ada.sent, "Yes"); is("Ada's are read", bell.count, 4) }],
        [700, () => { number("the number went down", 4); quiet("reading does not ring"); var r = NotifService.unread.find(n => n.summary === "Report"); pop.notifApp = "Mail"; pop.notifSummary = "Report"; pop.live = r; find(pop, "popFront").open(); is("opened", bell.count, 3);
                NotifService.dismissNotification(NotifService.unread.find(n => n.summary === "Weekly")); is("dismissed", bell.count, 2);
                pop.notifApp = "Game"; pop.notifSummary = "Daily"; pop.live = null; find(pop, "popClose").pressed(); is("closed", bell.count, 1);
                // many at once
                film = []; rung = 0; for (var i = 0; i < 11; i++) come("Mail", "Letter " + i) }],
        [1900, () => { number("twelve", 12); var a = film.map(f => f[0]); if (Math.max(...a) < 12) bad.push("ten at once: it does not swing: " + Math.max(...a)); var pill = part("bellPill"), b = part("bellBadge"); if (pill.width <= 36 || b.x + b.width > pill.width) bad.push("12 does not fit: " + b.x + "+" + b.width + " in " + pill.width); snap("twelve"); Waiting.preview(150) }],
        [900, () => { number("ninety-nine and more", 150); var pill = part("bellPill"), b = part("bellBadge"); if (b.x + b.width > pill.width) bad.push("99+ does not fit: " + b.x + "+" + b.width + " in " + pill.width); snap("many"); is("the island's symbol stays away", Waiting.resting, false); Waiting.preview(-1); hub.dismiss();
                // behind the overview it does not swing
                bar.overviewVisible = true; film = []; come("Mail", "Behind") }],
        [300, () => { is("behind the overview", [bell.count, film.some(f => f[2])], [13, false]); bar.overviewVisible = false; hub.dismiss(); Svc.BarControls.open("x", ""); tc.mouseClick(bell, bell.width - 2, 18); is("a press on it opens the board, the controls make way", [Svc.BarControls.board, Svc.BarControls.controls, asked], [true, false, ""]); Svc.BarControls.close();
                tc.mouseClick(date, 30, 18); is("the date opens the same", [Svc.BarControls.board, asked], [true, ""]); Svc.BarControls.close(); film = []; NotifService.markRead() }],
        [120, () => { is("it keeps its number while it leaves", [bell.visible, part("bellNumber").text], [true, "13"]) }],
        [800, () => { if (close < 2.5) bad.push("it came over the date: " + close); is("all read: gone", [bell.visible, bell.width, bell.runs], [false, 0, false]); is("the controls are back", apart(), keyAt);
                // no pill behind the date; no date at all
                Flags.barClock = "plain"; come("Mail", "A") }],
        [900, () => { is("beside a date without a pill", Math.round(at(date) - at(bell) - part("bellPill").width), 3); ShellConfig.options.topbar.clockTextVisible = false; ShellConfig.options.topbar.clockVisible = false }],
        [900, () => { is("without the date it is at the far right", [date.visible, at(bell) + part("bellPill").width], [false, 1000 - 12]); snap("alone"); ShellConfig.options.topbar.clockTextVisible = true; ShellConfig.options.topbar.clockVisible = true; Flags.barClock = "twotone";
                // without movement
                still.count = 1; is("no movement: there at once", [still.visible, still.width, find(still, "bellPicture").scale, find(still, "bellBadge").scale], [true, 36 + 3, 1, 1]); still.ring(); is("no movement: no swing", [still.angle, still.runs], [0, false]); still.count = 2; is("no movement: the number", [find(still, "bellNumber").text, find(still, "bellNumber").y, still.runs], ["2", 0, false]);
                is("on a light pill", [String(find(pale, "bellPill").color), String(find(bare, "bellPill").color)], ["#f3f4f6", "#00000000"]); snap("still") }],
        [120, () => {
                still.count = 0; is("no movement: gone at once", still.visible, false);
                // the island used alone keeps its own symbol, and an answered preview changes nothing there
                Flags.barStyle = "island"; is("used alone", Waiting.resting, true); Waiting.read("Mail", "A"); is("used alone, as before", NotifService.unread.length, 1); Flags.barStyle = "mac"; is("the Mac style", Waiting.resting, false) }],
        [250, () => {}]
    ]
    property int step: 0
    Timer { id: go; interval: 50; running: true; onTriggered: {
        if (root.step > 0) { try { root.steps[root.step - 1][1]() } catch (e) { root.bad.push("step " + root.step + ": " + e) } }
        if (root.step < root.steps.length) { interval = root.steps[root.step++][0]; restart() }
        else { console.log(root.bad.length ? "BARBELL FAIL " + root.bad.join(" | ") : "BARBELL PASS"); Qt.quit() } } }
}
QML
out="$(HOME="$tmp/home" XDG_CONFIG_HOME="$tmp/home/.config" XDG_STATE_HOME="$tmp/state" XDG_CACHE_HOME="$tmp/cache" SHOT="${SHOT:-}" \
    QML_IMPORT_PATH="$plugin" QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=rhi QSG_RHI_BACKEND=opengl QT_OPENGL=es2 \
    timeout 60 quickshell -p "$tmp/q/shell.qml" 2>&1 | sed -E 's/\x1b\[[0-9;]*m//g')"
fail=0
printf '%s\n' "$out" | grep -q "BARBELL PASS" || { printf '%s\n' "$out" | tail -25 | cut -c1-2500; fail=1; }
printf '%s\n' "$out" | grep -E "yemi/bar/|services/Waiting|NotifService|notchnotifpop" | grep -E "is not a type|ReferenceError|TypeError|Unable to assign|Binding loop|Cannot" && fail=1
# Clear all on the preview reads what is in it (needs the real island window)
grep -q 'onNotifClear: { for (const e of win.hub.notifStack) NativeSettings.Waiting.read(' "$qs_root/qi/rosa/overlays/IslandWindow.qml" || { echo "Clear all on the preview leaves them unread"; fail=1; }
[ "$fail" = 0 ] && echo "barbell: ok"
exit "$fail"
