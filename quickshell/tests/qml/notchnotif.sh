#!/usr/bin/env bash
# The island's Notifications page, layout B (qi/yemi/notchnotif/NotchNotif.qml; owner, 2026-12-25): it loads
# against the real shell with sample notifications (plain objects, no notification server), lists the apps
# newest first with their counts, shows the newest app's notifications on the right with the newest open,
# switches app on a tap, opens another row on a tap, shows "No notifications" when empty, and the Do not
# disturb pill and the shell's Flags.dnd follow each other (NotchBridge). Layout C (stacks): one stack per app
# with "+N", a tap spreads it (title, live cards in a row, the others gone), Back folds it. Checks that rosa's page 4 is this
# page (patch rosanotifications). SHOT=<dir> saves pictures there.
#   bash quickshell/tests/qml/notchnotif.sh        exit 0 = pass
set -u
here="$(cd "$(dirname "$0")" && pwd)"
qs_root="$(cd "$here/../.." && pwd)"
tmp="$(mktemp -d)"
. "$(dirname "$0")/throwaway-home.inc"
trap 'rm -rf "${tmp:?}"' EXIT
cp -a "$qs_root/." "$tmp/"
mkdir -p "$tmp/state"
cat > "$tmp/shell.qml" <<'QML'
import QtQuick
import Quickshell
import qs.qi.ui.topbar.statusarea.notifcenter
import qs.qi.services
import "singletons" as QsS
import "qi/yemi" as Yemi
import "qi/yemi/notchnotif" as NN
import "qi/yemi/notchnotif/notchnotif.js" as N
ShellRoot {
    id: root
    Yemi.NotchBridge { keys: false }
    readonly property double t0: Date.now()
    function n(app, summary, body, minsAgo, reply) {
        return { appName: app, summary: summary, body: body, image: "", actions: [], hasInlineReply: !!reply, inlineReplyPlaceholder: "", at: t0 - minsAgo * 60000 };
    }
    property var groups: [
        { appName: "Mail", items: [n("Mail", "Your order has shipped", "It should arrive on Friday", 60), n("Mail", "Weekly report", "Here are this week's numbers", 180)] },
        { appName: "Discord", items: [n("Discord", "Ada", "Are we still on for tonight? I can bring the snacks", 2, true), n("Discord", "Ada", "Also send me that file", 4, true), n("Discord", "Game night", "Sam: who's hosting this week?", 9, true)] },
        { appName: "Calendar", items: [n("Calendar", "Team sync in 10 minutes", "Room 2 · with Sam and Ada", 0)] }
    ]
    FloatingWindow {
        implicitWidth: N.WIDTH; implicitHeight: N.HEIGHT
        color: "#17181b"
        Rectangle { id: shot; width: N.WIDTH; height: N.HEIGHT; color: "#17181b"
            NN.NotchNotif { id: page; x: 22; y: 16; width: N.WIDTH - 44; height: N.HEIGHT - 44
                appGroups: root.groups; systemGroups: [{ appName: "System", items: [root.n("System", "Battery at 20%", "About 1 h 10 min left", 12)] }]
                received: x => x.at }
        }
    }
    function find(item, name) {
        if (!item) return null;
        if (item.objectName === name) return item;
        var kids = item.children || [];
        if (item.contentItem && kids.indexOf(item.contentItem) < 0) kids = kids.concat([item.contentItem]);
        for (var i = 0; i < kids.length; i++) { var f = find(kids[i], name); if (f) return f; }
        return null;
    }
    function snap(name) { var d = Quickshell.env("SHOT"); if (d) shot.grabToImage(r => r.saveToFile(d + "/" + name + ".png")); }
    property var bad: []
    property int step: 0
    property var steps: [
        () => {
            if (JSON.stringify(page.list.map(g => g.app)) !== JSON.stringify(["Calendar", "Discord", "System", "Mail"])) bad.push("order " + page.list.map(g => g.app));
            if (page.appsLook.app !== "Calendar") bad.push("first app " + page.appsLook.app);
            if (N.total(page.list) !== 7) bad.push("total " + N.total(page.list));
            if (!find(page, "notifApp-Discord")) bad.push("no Discord row");
            page.appsLook.chosen = "Discord";
        },
        () => {
            if (find(page, "notifMainTitle").text !== "Discord") bad.push("title " + find(page, "notifMainTitle").text);
            if (page.appsLook.items.length !== 3) bad.push("items " + page.appsLook.items.length);
            if (!find(page, "notifRow-2")) bad.push("no third row");
            if (!find(page, "notifReply") || !find(page, "notifReply").visible) bad.push("no reply box on the open row");
        },
        () => snap("notif-apps"),
        () => { page.appsLook.openIndex = 2; },
        () => { if (!find(page, "notifRow-2") || find(page, "notifRow-2").height <= find(page, "notifRow-1").height) bad.push("row 2 did not open"); snap("notif-open"); },
        () => { QsS.Flags.dnd = false; },
        () => { if (NotifService.dndEnabled) bad.push("dnd: shell off, island on"); QsS.Flags.dnd = true; },
        () => { if (!NotifService.dndEnabled) bad.push("dnd: shell on did not reach the island");
                // what Do not disturb keeps quiet is counted, until it is seen or Do not disturb goes off
                var note = t => ({ appName: "Chat", appIcon: "", summary: t, body: "", image: "", urgency: 1, actions: [], dismiss: () => {} });
                NotifService.pushPopup(note("one")); NotifService.pushPopup(note("two"));
                if (NotifService.held.length !== 2) bad.push("held: " + NotifService.held.length + ", want 2");
                NotifService.heldSeen();
                if (NotifService.held.length !== 0) bad.push("held: seen did not clear");
                NotifService.pushPopup(note("three")); NotifService.dndEnabled = false;
                if (NotifService.held.length !== 0) bad.push("held: turning it off did not clear"); },
        () => { if (QsS.Flags.dnd !== false) bad.push("dnd: island off did not reach the shell"); },
        () => { // what waits on the resting island: newest first, not the passing ones, none once the page is seen
                var note = (t, more) => Object.assign({ appName: "Chat", appIcon: "", summary: t, body: "", image: "", urgency: 1, actions: [], dismiss: () => {} }, more || {});
                page.visible = false; NotifService.markRead();
                NotifService.pushPopup(note("first")); NotifService.pushPopup(note("second")); NotifService.pushPopup(note("volume", { urgency: 0 }));
                if (Waiting.items.map(i => i.who).join() !== "second,first" || !Waiting.resting) bad.push("waiting: " + Waiting.items.map(i => i.who));
                NotifService.dndEnabled = true; if (Waiting.resting) bad.push("waiting: shows with Do not disturb on"); NotifService.dndEnabled = false;
                page.visible = true; if (Waiting.items.length) bad.push("waiting: seeing the page did not clear them");
                page.visible = false; NotifService.pushPopup(note("third")); var kept = NotifService.trackedCount; Waiting.clear();
                if (Waiting.items.length || NotifService.trackedCount !== kept) bad.push("waiting: Clear marks them seen and keeps them on the page");
                Waiting.preview(5); if (Waiting.items.length !== 5) bad.push("waiting: pretend"); Waiting.clear(); if (Waiting.resting) bad.push("waiting: Clear ends the pretend");
                page.visible = true; },
        () => { page.lookOverride = "stacks"; },
        // layout C: stacks
        () => {
            var st = page.stacksLook.item;
            if (!st || page.appsLook.visible) { bad.push("stacks look did not load"); return; }
            var top = find(st, "notifCard-Discord-0");
            if (!top || top.more !== 2) bad.push("Discord stack top +N " + (top ? top.more : "none"));
            if (find(st, "notifCard-Discord-1").front) bad.push("a peeking card shows its words");
            if (top && top.live) bad.push("a folded card is live");
        },
        () => snap("notif-stacks"),
        () => page.stacksLook.item.openStack("Discord"),
        () => {
            var st = page.stacksLook.item;
            if (find(st, "notifStacksTitle").text !== "Discord") bad.push("spread title " + find(st, "notifStacksTitle").text);
            var c2 = find(st, "notifCard-Discord-2");
            if (!c2 || !c2.live || !c2.front || Math.abs(c2.x - N.spreadX(2)) > 1) bad.push("third Discord card not spread " + (c2 ? c2.x : "none"));
            var other = find(st, "notifCard-Mail-0");
            if (other && other.visible) bad.push("other stacks still show");
        },
        () => snap("notif-stacks-open"),
        () => find(page.stacksLook.item, "notifStacksBack").pressed(),
        () => {},
        () => { var st = page.stacksLook.item; if (st.openApp !== "" || find(st, "notifStacksTitle").text !== "Notifications") bad.push("back did not fold"); },
        () => { page.appGroups = []; page.systemGroups = []; },
        () => { if (!find(page.stacksLook.item, "notifStacksDnd")) bad.push("stacks empty"); snap("notif-stacks-empty"); },
        () => { page.lookOverride = "apps"; },
        () => { if (page.list.length !== 0 || !find(page, "notifMain")) bad.push("not empty"); snap("notif-empty"); }
    ]
    Timer {
        interval: 500; running: true; repeat: true
        onTriggered: {
            var s = step++;
            if (s < steps.length) { steps[s](); return; }
            console.log("RESULT NOTCHNOTIF " + (bad.length ? bad.join("; ") : "ok"));
            Qt.quit();
        }
    }
}
QML
mkdir -p "$tmp/home/.config/yemi-shell/core"      # never the real settings (a notification adds its app to a list there)
log="$(cd "$tmp" && HOME="$tmp/home" XDG_CONFIG_HOME="$tmp/home/.config" XDG_STATE_HOME="$tmp/state" QT_QPA_PLATFORM=offscreen timeout 60 quickshell -p "$tmp/shell.qml" 2>&1 | sed -E 's/\x1b\[[0-9;]*m//g')"
errors="$(printf '%s\n' "$log" | grep -E 'notchnotif/|NotchBridge' | grep -E 'is not a type|ReferenceError|TypeError|is not defined|unavailable|Unable to assign|Cannot assign|Cannot read' || true)"
fail=0
if [ -n "$errors" ]; then printf 'errors:\n%s\n' "$errors"; fail=1; fi
if ! printf '%s\n' "$log" | grep -q 'RESULT NOTCHNOTIF ok'; then
    printf '%s\n' "$log" | grep 'RESULT NOTCHNOTIF' || printf '%s\n' "$log" | tail -25
    fail=1
fi
d="$qs_root/qi/rosa/overlays/IslandDashboard.qml"
grep -qF 'YEMI-Shell: Notifications page' "$d" && grep -qE '\|\| panel\.page===8 \|\| panel\.page===1( \|\| panel\.page===[0-9]+)* \|\| panel\.page===4[ )]' "$d" \
  || { echo "rosa is not patched for the Notifications page (run qi/tools/qi-yemi.py)"; fail=1; }
[ "$fail" = 0 ] && echo "PASS notchnotif" || { echo "FAIL notchnotif"; exit 1; }
