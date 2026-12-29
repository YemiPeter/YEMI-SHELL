#!/usr/bin/env bash
# The board under the bar's date (owner, 2026-12-29; docs/BAR.md, step 6): the calendar on top, a stack of notifications for each app
# below, with the real bar, the real list of notifications and pretend messages:
#  - the bell and the date open it, a second press closes it, and it and the controls are never open together; the island opens nothing;
#  - open, everything counts as read: the bell goes, a new message lands in the list without a ring or a preview;
#  - the calendar: today, its events (of the shell and of Online Accounts), another day, months, Today, more events than fit;
#  - a stack spreads downwards and folds, one at a time; reply, open, a button of its own, dismiss, clear an app, clear all;
#  - never higher than it may be, at any moment of a movement; what was closed by its sender stays without a reply;
#  - a message stays open after its preview, one passing through does not, and used alone the island closes it as before; its sender
#    changes it: it comes in again, once, as the newest, not for a download that counts up;
#  - previews hidden, long names, no movement.
# Throwaway home, no sound, no real calendar. SHOT=<dir> saves pictures (with the colours of your wallpaper, read only).
#   bash quickshell/tests/qml/barboard.sh        exit 0 = pass
set -u
here="$(cd "$(dirname "$0")" && pwd)"
qs_root="$(cd "$here/../.." && pwd)"
tmp="$(mktemp -d)"
plugin="${XDG_DATA_HOME:-$HOME/.local/share}/yemi-shell/lib/qt-6/qml"
colours="${XDG_CACHE_HOME:-$HOME/.cache}/yemi-shell/colors.json"
. "$(dirname "$0")/throwaway-home.inc"
trap 'rm -rf "${tmp:?}"' EXIT
mkdir -p "$tmp/q" "$tmp/home/.cache/yemi-shell" "$tmp/state/quickshell"
cp -a "$qs_root/." "$tmp/q/"
[ -n "${SHOT:-}" ] && [ -f "$colours" ] && cp "$colours" "$tmp/home/.cache/yemi-shell/"
# the island's own window needs a real desktop: the copy goes without it; no sound; and a pretend Online Accounts calendar
python3 -I - "$tmp/q" <<'PY'
import sys
q = sys.argv[1]
f = q + "/qi/rosa/overlays/Island.qml"; s = open(f).read(); a = s.rindex("    Variants {\n        model: Quickshell.screens"); assert "IslandWindow" in s[a:]
open(f, "w").write(s[:a] + "}\n")
f = q + "/qi/ui/topbar/statusarea/notifcenter/NotifService.qml"; s = open(f).read(); assert s.count("NotificationAudio.play(false") == 1
open(f, "w").write(s.replace("NotificationAudio.play(false", "(() => {})(false"))
open(q + "/scripts/calendar-sync.py", "w").write('import json, datetime\nprint(json.dumps({"ok": True, "calendars": [], "events": [{"id": "o1", "date": datetime.date.today().isoformat(), "time": "", "text": "From the online calendar", "colour": "#22d3ee"}]}))\n')
PY
echo '{"barStyle":"mac","schemaVersion":1}' > "$tmp/state/quickshell/flags.json"
cat > "$tmp/q/shell.qml" <<'QML'
import QtQuick
import QtTest
import Quickshell
import qs.qi.services
import qs.qi.ui.topbar.statusarea.notifcenter
import qs.qi.rosa.overlays as Rosa
import "qi/yemi" as Yemi
import "qi/yemi/bar" as YemiBar
import "qi/yemi/barboard" as Board
import "qi/yemi/barboard/barboard.js" as B
import "modules/island/services" as IslandSvc
import "modules/pill/Singletons" as PillS
import "services" as Svc
import "tests/qml/fakes" as Fakes
import "singletons"
ShellRoot {
    id: root
    property var bad: []
    property string asked: ""
    property int rung: 0
    property int left: 0
    property string launched: ""
    Fakes.BarStandIns { id: devices }
    Rosa.Island { id: hub }
    Yemi.NotchBridge { keys: false }
    Connections { target: IslandSvc.IslandState; function onToggleRequested(tab) { root.asked = tab } }
    Connections { target: Waiting; function onRang() { root.rung++ } }
    Board.BoardModel { id: m; open: Svc.BarControls.board; onLeave: { root.left++; Svc.BarControls.close() } }
    FloatingWindow {
        id: w; implicitWidth: 1000; implicitHeight: 860
        Rectangle { id: shot; width: 1000; height: 860; gradient: Gradient { GradientStop { position: 0; color: "#33586b" } GradientStop { position: 1; color: "#1c2c36" } }
            Item { width: 1000; height: 44; YemiBar.Bar { id: bar; hostWindow: w; model: devices; apps: QtObject { property var apps: [] } } }
            Board.BarBoard { id: board; x: 1000 - width - 12; y: 54; model: m; opened: Svc.BarControls.board; visible: opened; onOpenedChanged: if (opened) begin() } }
        TestCase { id: tc; when: false }
    }
    Component { id: action; QtObject { property string identifier; property string text; property var note; function invoke() { root.launched += text + " "; if (note && !note.resident) note.dismiss() } } }
    Component { id: note
        QtObject { property int id: 0; property string appName: ""; property string appIcon: ""; property string desktopEntry: ""; property string summary: ""; property string body: "Hi"; property string image: ""
            property int urgency: 1; property var hints: ({}); property var actions: []; property bool hasInlineReply: false; property string inlineReplyPlaceholder: ""; property bool tracked: false; property bool resident: false
            signal closed(int reason)
            property string sent: ""
            function dismiss() { if (tracked) { tracked = false; closed(2) } }
            function expire() { if (tracked) { tracked = false; closed(1) } }
            function sendInlineReply(t) { sent = t; dismiss() } } }     // as a real one: answered, it closes
    property int ids: 0
    function come(app, who, more) { const n = note.createObject(root, Object.assign({ id: ++ids, appName: app, summary: who }, more || {}));
        if (more && more.acts) n.actions = more.acts.map(a => action.createObject(n, { identifier: a, text: a === "default" ? "" : a, note: n }));
        n.tracked = true; PillS.Notifs.received(n); return n }
    function find(item, name) { if (!item || item.visible === false) return null; if (item.objectName === name) return item; for (var c of item.children || []) { var x = find(c, name); if (x) return x } return null }
    function card(n) { var k = Object.keys(m.byKey).find(k => m.byKey[k].n.id === n.id || m.byKey[k].n === n); return k ? find(board, "card-" + k) : null }
    function get(name, where) { var i = find(where || board, name); if (!i) bad.push("nothing called " + name + " (step " + step + ")"); return i }
    function press(name, where) { var i = get(name, where); if (i) tc.mouseClick(i) }
    function says(name, text, where) { var i = get(name, where); if (i && i.text !== text) bad.push(name + " says '" + i.text + "', not '" + text + "'") }
    function is(what, a, b) { var x = JSON.stringify(a), y = JSON.stringify(b); if (x !== y) bad.push(what + ": " + x + ", not " + y) }
    function gone(name, where) { if (find(where || board, name)) bad.push(name + " is there (step " + step + ")") }
    function names() { return m.stacks.map(s => s.app + " " + s.cards.length) }
    readonly property var stacks: find(board, "boardStacks")
    function today(off) { var d = new Date(m.day.getFullYear(), m.day.getMonth(), m.day.getDate() + (off || 0)); return d.getFullYear() + "-" + B.two(d.getMonth() + 1) + "-" + B.two(d.getDate()) }
    function snap(n) { var s = Quickshell.env("SHOT"); if (s) shot.grabToImage(r => r.saveToFile(s + "/board-" + n + ".png")) }
    property var fronts: []
    Connections { target: m; function onStacksChanged() { root.fronts.push(m.stacks.filter(s => s.app === "Chat").map(s => s.app + " " + s.cards[0].title).join()) } }
    property real highest: 0
    property int moved: 0
    Timer { interval: 16; repeat: true; running: true; onTriggered: if (board.opened) root.highest = Math.max(root.highest, board.height) }
    Connections { target: board; function onHeightChanged() { root.moved++ } }
    property var a: ({})
    // [how long to wait first, or what to wait for; what then]; a string is a picture, only with SHOT
    property var steps: [
        // no real app or window: "Open" could start one of this computer's
        [100, () => { Svc.PowerAlerts.fake(64, 0); NotifService.applicationWindows = []; NotifService.applicationLookup = id => id === "Music" ? { id: "music", name: "Music", startupClass: "", execute: () => root.launched += "started " } : null }],
        [2600, () => { ShellConfig.options.topbar.islandProvider = "rosa"; NotifService.dndEnabled = false; m.day = new Date(2026, 11, 28, 14, 32) }],
        // nothing yet: the date opens it, the island is not asked
        [600, () => { hub.dismiss(); NotifService.markRead(); is("closed", [board.opened, m.live, NotifService.centerOpened], [false, false, false]); Svc.BarControls.open("", ""); tc.mouseClick(find(bar, "menubar-date"), 30, 18);
                      is("the date opens the board, the controls make way", [Svc.BarControls.board, Svc.BarControls.controls, asked, NotifService.centerOpened], [true, false, "", true]) }],
        [500, () => { says("boardWeekday", "Monday"); says("boardBig", "28"); says("boardMonth", "Dec"); says("boardLine", "Today, Monday 28 December"); says("boardFree", "Nothing planned"); gone("boardToday"); gone("boardClearAll"); gone("boardCount")
                      get("boardNone"); says("boardNoneLine", "You're all caught up"); is("its height", board.height, 14 + B.cardHeight(35, 0) + 52 + 146) }],
        ["empty"],
        [10, () => { tc.mouseClick(find(bar, "menubar-date"), 30, 18); is("a second press closes it", [Svc.BarControls.opened, NotifService.centerOpened], [false, false]) }],
        // messages while it is closed; the bell opens it, and is gone
        [100, () => { a.ada = come("Chat", "Ada", { hasInlineReply: true, body: "Are we still on for tonight? I could be there at eight, or a little later if that is better for you both, and I could bring something to eat too" }); a.build = come("Mail", "Build passed", { body: "All green", acts: ["default", "Archive"] });
                      a.ben = come("Chat", "Ben", { hasInlineReply: true, body: "Sent you the file" }); for (var i = 0; i < 4; i++) a["c" + i] = come("Chat", "Cy " + i, { hasInlineReply: true }); a.disk = come("Files", "Disk almost full", { body: "" }) }],
        [500, () => { is("the bell counts", [Waiting.count, rung], [8, 8]); is("the preview is up", hub.kind, "notif"); hub.dismiss(); is("the preview left, they stay open for an answer", [a.disk.tracked, a.ada.tracked, a.c0.tracked, a.build.tracked], [true, true, true, true]); tc.mouseClick(find(bar, "bar-bell"), 12, 18); is("the bell opens it", [Svc.BarControls.board, asked, Waiting.count], [true, "", 0]) }],
        [600, () => { is("a stack for each app", names(), ["Files 1", "Chat 6", "Mail 1"]); says("boardCount", "8"); gone("boardNone"); gone("cardOpen"); gone("boardFold")
                      is("folded", [card(a.disk).y, card(a.c3).y, card(a.c2).y, card(a.c1).y, card(a.build).y, card(a.disk).height], [0, 86, 94, 102, 188, 76]); is("behind them nothing is built", card(a.ada), null)
                      says("cardFrom", "Chat", card(a.c3)); says("cardAge", " · now", card(a.c3)); says("cardTitle", "Cy 3", card(a.c3)); says("cardCount", "6", card(a.c3)); gone("cardCount", card(a.disk)); gone("cardTitle", card(a.c2)) }],
        ["folded"],
        // spread, and its name comes to the top
        [10, () => { rung = 0; tc.mouseClick(card(a.c3), 200, 60) }],
        [700, () => { says("boardName", "Chat"); is("spread", [card(a.c3).y, card(a.c2).y, card(a.ada).height, card(a.ben).height, card(a.c3).width], [86 + 36, 86 + 36 + 127, 136, 119, 344]); is("its name at the top", get("boardFlow").contentY, 86)
                      is("no higher than it may be", board.height, 760); for (var n of [a.c3, a.c2, a.c1, a.c0, a.ben, a.ada]) says("cardTitle", n.summary, card(n)); get("cardReply", card(a.c3)); get("cardOpen", card(a.c3)); gone("cardCount", card(a.c3)); if (board.needsKeyboard) bad.push("it takes the keyboard unasked") }],
        ["spread"],
        // one that comes while it is open: on top of its stack, no ring, no preview; and the reply being typed stays
        [10, () => { hub.dismiss(); var f = get("cardField", card(a.c3)); tc.mouseClick(f, 40, 16); if (!board.needsKeyboard) bad.push("no keyboard to type with"); get("cardReply", card(a.c3)).insert(0, "On my w"); get("cardReply", card(a.c3)).textEdited(); a.dee = come("Chat", "Dee", { hasInlineReply: true, inlineReplyPlaceholder: "Reply to Dee…" }) }],
        [600, () => { is("it lands in the list, where the eye is", [names()[0], card(a.dee).y, card(a.c3).y, get("boardFlow").contentY, Waiting.count, rung, hub.kind], ["Chat 7", 36, 36 + 127, 0, 0, 0, "clock"]); is("what was typed stays", [get("cardReply", card(a.c3)).text, board.needsKeyboard], ["On my w", true])
                      get("cardReply", card(a.c3)).text = "On my way"; press("cardSend", card(a.c3)); is("answered", [a.c3.sent, board.needsKeyboard], ["On my way", false]) }],
        [500, () => { says("cardBody", "You: On my way", card(a.c3)); gone("cardField", card(a.c3)); get("cardOpen", card(a.c3)); is("an answered one stays", names()[0], "Chat 7"); press("cardSend", card(a.dee)); is("an empty reply is not sent", [a.dee.sent, a.dee.tracked], ["", true]) }],
        ["answered"],
        // dismissed: slides out, the others move up
        [10, () => { press("cardClose", card(a.dee)) }],
        [120, () => { var i = find(board, "boardFlow"); is("one less; what is newest is on top", names(), ["Files 1", "Chat 6", "Mail 1"]) }],
        [700, () => { is("moved up, and the eye stays with the spread one", [card(a.c3).y, get("boardFlow").contentY], [86 + 36, 86]); a.ben.dismiss() }],                 // its sender closes one
        [100, () => { gone("cardField", card(a.ben)); says("cardTitle", "Ben", card(a.ben)); fronts = []; m.dismiss(String(a.c1.id)); is("one from the middle: nothing jumps to the front", fronts, ["Chat Cy 3"]); press("boardFold") }],
        [600, () => { gone("cardOpen"); is("folded again", [card(a.c3).y, card(a.disk).y, card(a.build).y, find(board, "boardFlow").contentY], [86, 0, 188, 0]); tc.mouseClick(card(a.build), 100, 50) }],
        // another: only one is spread; its own button; Open without anywhere to go
        [600, () => { says("boardName", "Mail"); get("cardAct-0", card(a.build)); gone("cardAct-1", card(a.build)); gone("cardField", card(a.build)); press("cardAct-0", card(a.build)); is("its own button", [launched, names()], ["Archive ", ["Files 1", "Chat 5"]]) }],
        [600, () => { gone("boardFold"); tc.mouseClick(card(a.disk), 100, 50) }],
        [600, () => { press("cardOpen", card(a.disk)); is("nowhere to go", [left, Svc.BarControls.board], [0, true]); says("cardBody", "There is nothing to open", card(a.disk)); press("boardClearApp") }],
        [600, () => { is("an app cleared", names(), ["Chat 5"]); a.web = come("Web", "Order sent", { acts: ["default"] }); a.song = come("Music", "Now playing") }],
        [500, () => tc.mouseClick(card(a.web), 100, 50)],
        [600, () => { launched = ""; press("cardOpen", card(a.web)); is("opened: the board makes way", [launched, left, Svc.BarControls.opened], [" ", 1, false]); launched = ""; Svc.BarControls.toggleBoard("") }],
        [500, () => tc.mouseClick(card(a.song), 100, 50)], [600, () => { press("cardOpen", card(a.song)); is("an app without a window is started", [launched, left], ["started ", 2]) }],
        // many, then all gone at once; the board goes down with them and never up
        [300, () => { for (var i = 0; i < 40; i++) come("Bot", "Line " + i); for (var j = 0; j < 7; j++) come("An app with a very long name number " + j, "A title that is far too long to fit on one line of a card like this one"); hub.dismiss(); Svc.BarControls.toggleBoard("") }],
        [600, () => { is("all of them", [m.total, board.height, get("boardCount").text], [m.total, 760, String(m.total)]); if (m.total < 53) bad.push("lost some: " + m.total); if (find(board, "boardFlow").contentHeight < 700) bad.push("nothing to scroll")
                      var f = get("cardFrom", card(m.stacks[0].cards[0].n)); var g = get("cardAge", f.parent); if (g.x + g.width > 240 || !f.truncated || g.truncated) bad.push("a long name hides the time: " + g.x) }],
        ["many"],
        [10, () => { tc.mouseClick(find(board, "card-" + m.stacks[0].cards[0].key), 100, 50) }],
        [600, () => { var c = get("boardClearApp"), n = get("boardFold"); if (n.x + n.width > c.x) bad.push("the name runs into Clear"); is("a short key", c.name, "Clear"); is("still no higher", highest, 760) }],
        ["long"],
        [10, () => { fronts = []; press("boardClearAll"); is("all in one change", fronts.length, 1) }],
        [900, () => { is("all gone", [m.total, names(), Waiting.count], [0, [], 0]); get("boardNone"); gone("boardClearAll"); is("down again", board.height, 14 + B.cardHeight(35, 0) + 52 + 146); is("no card left behind", stacks.children.length > 0 && find(board, "boardFlow").contentItem.children.filter(c => String(c.objectName).startsWith("card-")).length, 0) }],
        // the calendar, with the real two lists
        [10, () => { m.day = new Date(); for (var e of [["9:30", "Call with Ada"], ["18:05", "Gym"], ["20:00", "A film with a name that is much too long to be shown on one line here"], ["21:30", "Late"]]) PillS.Events.add(today(), "", e[0], "", e[1], 0, ""); PillS.Events.add(today(1), "", "08:00", "", "Dentist", 0, "") }],
        [600, () => { highest = 0; is("today's", m.events.filter(e => e.date === today()).length, 5); says("boardLine", B.dayLine(today(), today(), 5)); says("boardEvent", "From the online calendar"); var f = get("boardEvents"); is("more than fit: it scrolls", [f.height, f.interactive], [114, true]); is("three dots", B.dots(m.events, [today()])[today()].length, 3) }],
        ["events"],
        [10, () => { for (var i = 0; i < 9; i++) come("App " + i, "Note") }],
        [600, () => { press("day-" + today(1)) }],
        [500, () => { says("boardBig", String(+today(1).slice(8))); says("boardLine", B.dayLine(today(1), today(), 1)); says("boardEvent", "Dentist"); get("boardToday"); highest = 0; press("boardToday") }],
        [600, () => { says("boardBig", String(+today().slice(8))); gone("boardToday"); is("a busy day never makes it too high for a moment", highest, 760); m.day = new Date(2026, 11, 28); m.events = [] }],
        [100, () => press("boardNext")], [450, () => { says("boardMonth", "Jan"); says("boardBig", "1"); says("boardWeekday", "Friday"); var n = get("boardNext"), at = n.mapToItem(board, 0, 0).y; a.arrow = at; press("boardNext"); press("boardNext"); press("boardNext"); press("boardNext") }],
        [450, () => { says("boardMonth", "May"); is("the arrows stay, six weeks fit", [get("boardNext").mapToItem(board, 0, 0).y, find(board, "day-2027-05-31") !== null], [a.arrow, true]); is("six weeks, no higher", board.height, 760) }],
        ["six"],
        [10, () => { press("boardToday") }], [450, () => { says("boardBig", "28"); press("day-2026-12-01") }], [450, () => { press("boardPrev"); press("boardNext") }], [450, () => { says("boardBig", "28"); press("day-2027-01-02") }], [450, () => { says("boardMonth", "Jan"); says("boardBig", "2") }],
        // opened again: today, everything folded
        [10, () => { Svc.BarControls.close(); is("closed", [m.live, m.stacks.length], [false, 0]); Svc.BarControls.toggleBoard("") }], [300, () => { says("boardBig", "28"); gone("boardFold"); gone("boardToday") }],
        // previews hidden
        [10, () => { SettingsPreferences.notifications.previews = "never"; a.sec = come("Bank", "Your code is 1234", { body: "1234", hasInlineReply: true }) }],
        [500, () => { says("cardTitle", "Bank", card(a.sec)); says("cardBody", "", card(a.sec)); tc.mouseClick(card(a.sec), 100, 50) }],
        [600, () => { gone("cardField", card(a.sec)); get("cardOpen", card(a.sec)); SettingsPreferences.notifications.previews = "always" }],
        [100, () => { says("cardTitle", "Your code is 1234", card(a.sec)); get("cardField", card(a.sec)); board.moving = false; NotifService.dndEnabled = true; moved = 0; press("boardFold") }],
        // without movement everything is there at once
        [40, () => { gone("cardOpen"); press("boardClearAll"); moved = 0; is("at once down", board.height, 14 + B.cardHeight(35, 0) + 52 + 146) }], [120, () => { get("boardNone"); says("boardNoneLine", "Do not disturb is on"); is("nothing moves", moved, 0); press("boardNext"); says("boardBig", "1"); is("at once", get("boardBig").opacity, 1); board.moving = true; NotifService.dndEnabled = false }],
        [300, () => { Svc.BarControls.open("", "wifi"); is("the controls take its place", [Svc.BarControls.board, Svc.BarControls.controls, NotifService.centerOpened, m.live], [false, true, false, false]) }],
        [10, () => { tc.mouseClick(find(bar, "bar-controls"), 8, 18); is("their button closes them", Svc.BarControls.opened, false); is("the island was never asked", asked, "") }],
        // open after its preview; changed by its sender
        [10, () => { SettingsPreferences.notifications.duration = 300; rung = 0; hub.dismiss(); a.up = come("Chat", "1 new", {}); a.song = come("Player", "Song", { hints: { transient: true } }); a.load = come("Web", "1 of 9", { hints: { value: 10 } }); a.last = come("Mail", "Last") }],
        [100, () => { a.up.summary = "2 new" }], [100, () => { is("while its preview is up it only changes", rung, 3); hub.dismiss(); is("one passing through goes", [a.up.tracked, a.song.tracked, a.last.tracked], [true, false, true]) }],
        [400, () => { is("counted", Waiting.count, 3); a.up.summary = "3 new"; a.up.body = "from Ada"; a.load.summary = "2 of 9" }],
        [100, () => { is("changed: it rings and shows once, and is one still", [rung, hub.kind, (hub.notifStack[0] || {}).summary, Waiting.count], [4, "notif", "3 new", 3]); hub.dismiss(); Svc.BarControls.toggleBoard("") }],
        [400, () => { is("now the newest", names(), ["Chat 1", "Mail 1", "Web 1", "Player 1"]); says("cardTitle", "3 new", card(a.up)); tc.mouseClick(card(a.last), 100, 50) }],
        [500, () => { tc.mouseClick(get("cardClose", card(a.last))); is("dismissed for its sender too", a.last.tracked, false); hub.dismiss(); Svc.BarControls.close(); Flags.barStyle = "island"; a.alone = come("Chat", "Alone"); hub.dismiss(); is("used alone, as before", a.alone.tracked, false); Flags.barStyle = "mac" }],
        [50, () => {}]
    ]
    property int step: 0
    property int waited: 0
    Timer { id: go; interval: 50; running: true; onTriggered: {
        if (root.step > 0) { var s = root.steps[root.step - 1]; try { if (typeof s[0] === "string") root.snap(s[0]); else s[1]() } catch (e) { root.bad.push("step " + root.step + ": " + e) } }
        if (root.step < root.steps.length) { var t = root.steps[root.step++][0], was = root.step > 1 && typeof root.steps[root.step - 2][0] === "string"; interval = (typeof t === "string" ? 1 : t) + (was && Quickshell.env("SHOT") ? 150 : 0); restart() }
        else { console.log(root.bad.length ? "BARBOARD FAIL " + root.bad.join(" | ") : "BARBOARD PASS"); Qt.quit() } } }
}
QML
out="$(HOME="$tmp/home" XDG_CONFIG_HOME="$tmp/home/.config" XDG_STATE_HOME="$tmp/state" XDG_CACHE_HOME="$tmp/home/.cache" SHOT="${SHOT:-}" \
    QML_IMPORT_PATH="$plugin" QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=rhi QSG_RHI_BACKEND=opengl QT_OPENGL=es2 \
    timeout 75 env -u WAYLAND_DISPLAY -u HYPRLAND_INSTANCE_SIGNATURE -u NIRI_SOCKET quickshell -p "$tmp/q/shell.qml" 2>&1 | sed -E 's/\x1b\[[0-9;]*m//g')"
fail=0
printf '%s\n' "$out" | grep -q "BARBOARD PASS" || { printf '%s\n' "$out" | grep -E "BARBOARD|caused by|is not a type|ERROR" | tail -12 | cut -c1-4000; fail=1; }
printf '%s\n' "$out" | grep -E "yemi/bar|services/BarControls|NotifService" | grep -E "is not a type|ReferenceError|TypeError|Unable to assign|Binding loop|Cannot" | sort -u | head -12 | cut -c1-300 | grep . && fail=1
[ "$fail" = 0 ] && echo "barboard: ok"
exit "$fail"
