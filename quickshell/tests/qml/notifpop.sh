#!/usr/bin/env bash
# A notification arriving on the island (qi/yemi/notchnotifpop/NotifPop.qml; owner, 2026-12-26), loaded against
# the real shell with sample notifications only (stand-ins for the live ones: nothing is sent or opened).
# A "drop" (the default): one message straight on the island, no tile (owner, 2026-12-29), +N more steps on, X dismisses, a chat's reply is sent, Open runs the default.
# B "glance": one narrow line until hover, then the card. C "stack": cards peek behind, the pager steps and
# Clear all clears. Checks that rosa's island uses it (patch rosanotifpop*) and the corner banners are off
# while rosa's island runs. SHOT=<dir> saves pictures there.
#   bash quickshell/tests/qml/notifpop.sh        exit 0 = pass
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
import "qi/yemi/notchnotifpop" as NP
import "qi/yemi/notchnotifpop/notifpop.js" as PJ
import "qi/yemi/notchevents" as NE
import "singletons" as QsSingletons
ShellRoot {
    id: root
    FloatingWindow {
        implicitWidth: 484; implicitHeight: 260
        color: "#17181b"
        Rectangle { id: shot; width: 484; height: 260; color: "#17181b"
            NP.NotifPop { id: pop; x: 12; y: 12; width: pop.wantW; height: pop.wantH
                notifApp: "WhatsApp"; notifSummary: "Tolu"; notifBody: "Are we still on for tonight? I can bring the speaker and the extra cables."
                msgs: ["Are we still on for tonight? I can bring the speaker and the extra cables."]
                live: root.chat; total: 3; page: 0
                onDone: root.dones++
                onScroll: (s) => root.scrolls.push(s)
                onClearAll: root.cleared++
                onReply: (on) => root.replies.push(on) }
        }
    }
    // stand-ins for live notifications
    property QtObject chat: QtObject {
        property bool hasInlineReply: true
        property string inlineReplyPlaceholder: ""
        property string sent: ""
        property var actions: []
        function sendInlineReply(t) { sent = t }
    }
    property QtObject dl: QtObject {
        property bool hasInlineReply: false
        property var hints: ({ value: 64 })
        property var actions: []
    }
    property QtObject mail: QtObject {
        property bool hasInlineReply: false
        property int opened: 0
        property int marked: 0
        property var actions: [
            { identifier: "default", text: "Open", invoke: () => root.mail.opened++ },
            { identifier: "read", text: "Mark read", invoke: () => root.mail.marked++ }
        ]
    }
    property int dones: 0
    property int cleared: 0
    property var scrolls: []
    property var replies: []
    property var ran: []
    function find(item, name) {
        if (!item) return null;
        if (item.objectName === name) return item;
        var kids = item.children || [];
        for (var i = 0; i < kids.length; i++) { var f = find(kids[i], name); if (f) return f; }
        return null;
    }
    function shown(name) { var f = find(pop, name); return !!f && f.visible; }
    function snap(name) { var d = Quickshell.env("SHOT"); if (d) shot.grabToImage(r => r.saveToFile(d + "/" + name + ".png")); }
    property var bad: []
    property int step: 0
    property var steps: [
        () => {
            if (pop.look !== "drop") bad.push("default look " + pop.look);
            if (pop.wantW !== 440) bad.push("drop width " + pop.wantW);
            if (!shown("popFront") || shown("popGlance")) bad.push("drop shows the card");
            if (!shown("popMore") || find(pop, "popMore").text !== "+2 more") bad.push("more pill");
            if (!shown("popReply")) bad.push("no reply box for a chat");
            if (shown("popTile")) bad.push("a tile under the message");
            if (find(pop, "popTitle").text !== "Tolu") bad.push("title " + find(pop, "popTitle").text);
            if (!(pop.wantH > 90 && pop.wantH < 200)) bad.push("drop height " + pop.wantH);
        },
        () => snap("pop-drop"),
        () => { find(pop, "popMore").pressed(); find(pop, "popClose").pressed(); },
        () => {
            if (root.scrolls.join() !== "1") bad.push("more did not step on " + root.scrolls.join());
            if (root.dones !== 1) bad.push("X did not dismiss " + root.dones);
            var f = find(pop, "popFront"); f.reply(true); find(pop, "popReply").text = "See you at 8"; f.send();
        },
        () => {
            if (root.chat.sent !== "See you at 8") bad.push("reply not sent " + root.chat.sent);
            if (root.dones !== 2) bad.push("sending did not close it " + root.dones);
            pop.live = root.mail; pop.notifApp = "Mail"; pop.notifSummary = "Invoice 42"; pop.notifBody = "Your invoice is ready"; pop.msgs = []; pop.total = 1;
        },
        () => {
            if (shown("popReply") || !shown("popOpen")) bad.push("mail shows Open, not a reply box");
            if (Math.abs(pop.wantH - PJ.guess("drop")) > 2) bad.push("a one-line card is " + pop.wantH + ", the guess " + PJ.guess("drop"));
            if (shown("popMore")) bad.push("more pill for one");
            find(pop, "popFront").open();
        },
        () => {
            if (root.mail.opened !== 1) bad.push("Open did not run the default " + root.mail.opened);
        },
        () => snap("pop-drop-mail"),
        () => { pop.notifApp = "GitHub"; pop.notifSummary = "Sign-in code"; pop.notifBody = "Your sign-in code is 482913. It expires in 10 minutes."; },
        () => {
            var f = find(pop, "popFront");
            if (!shown("popCode") || find(pop, "popCode").text !== "482 913") bad.push("code card " + (find(pop, "popCode") || {}).text);
            if (!shown("popCopyCode") || shown("popOpen")) bad.push("code keys");
            if (root.ran.length) bad.push("code copied by itself");
        },
        () => snap("pop-code"),
        () => {
            var f = find(pop, "popFront"); f.run = (cmd) => root.ran.push(cmd.join(" ")); var d = root.dones; f.copyCode();
            if (root.ran.join() !== "wl-copy 482913") bad.push("copy code ran " + root.ran.join());
            if (root.dones !== d + 1) bad.push("copy code did not close it");
        },
        () => { pop.live = root.dl; pop.notifApp = "Firefox"; pop.notifSummary = "ubuntu-24.04.iso"; pop.notifBody = "64% · 2 min left"; },
        () => {
            var bar = find(pop, "popProgress");
            if (!bar || !bar.visible || Math.abs(bar.children[0].width / bar.width - 0.64) > 0.02) bad.push("progress bar");
            QsSingletons.Flags.islandFavourites = [];
            pop.live = root.chat; pop.notifApp = "WhatsApp"; pop.notifSummary = "Mum"; pop.notifBody = "Call me when you're free";
        },
        () => { if (shown("popFavEdge")) bad.push("edge before the star"); find(pop, "popStar").pressed(); },
        () => {
            if (JSON.stringify(QsSingletons.Flags.islandFavourites) !== '["Mum"]') bad.push("star did not add " + JSON.stringify(QsSingletons.Flags.islandFavourites));
            if (shown("popFavEdge")) bad.push("an edge without a tile");
        },
        () => snap("pop-favourite"),
        () => { find(pop, "popLater").pressed(); },
        () => {
            if (!shown("popLaterRow") || shown("popReply")) bad.push("later row");
            var d = root.dones; find(pop, "popLater-1h").pressed();
            if (NE.EventMemory.pending.length !== 1 || NE.EventMemory.pending[0].entry.summary !== "Mum") bad.push("later not kept");
            if (root.dones !== d + 1) bad.push("later did not close it");
            QsSingletons.Flags.islandFavourites = [];
        },
        () => {
            pop.live = root.chat; pop.notifApp = "WhatsApp"; pop.notifSummary = "Tolu"; pop.notifBody = "Are we still on for tonight?"; pop.total = 3;
            pop.lookOverride = "glance"; pop.near = false;
        },
        () => {
            if (pop.wantW !== 340 || pop.wantH !== 34) bad.push("glance line size " + pop.wantW + "x" + pop.wantH);
            if (find(pop, "popLine").text !== "Tolu: Are we still on for tonight?") bad.push("glance line " + find(pop, "popLine").text);
        },
        () => { if (!shown("popGlance") || shown("popFront")) bad.push("glance shows the line"); snap("pop-glance-line"); pop.near = true; },
        () => {},
        () => { if (pop.wantW !== 440 || !shown("popFront")) bad.push("glance did not grow " + pop.wantW); },
        () => snap("pop-glance-open"),
        () => { pop.lookOverride = "stack"; },
        () => {
            var peeks = 0; for (var i = 0; i < pop.children.length; i++) if (pop.children[i].objectName === "popPeek") peeks++;
            if (peeks !== 2) bad.push("stack peeks " + peeks);
            if (!shown("popPager") || find(pop, "popPage").text !== "1 of 3") bad.push("pager");
            if (shown("popMore")) bad.push("more pill in the stack");
            if (!shown("popTile")) bad.push("the stack without its tiles");
            if (pop.wantH !== pop.cardH + 2 * 9 + 34 + 8) bad.push("stack height " + pop.wantH);
        },
        () => snap("pop-stack"),
        () => { root.scrolls = []; find(pop, "popNext").pressed(); find(pop, "popClear").pressed(); },
        () => {
            if (root.scrolls.join() !== "1") bad.push("next " + root.scrolls.join());
            if (root.cleared !== 1) bad.push("clear all " + root.cleared);
            pop.page = 2;
        },
        () => { if (find(pop, "popPage").text !== "3 of 3") bad.push("last page " + find(pop, "popPage").text); }
    ]
    Timer {
        interval: 400; running: true; repeat: true
        onTriggered: {
            var s = step++;
            if (s < steps.length) { steps[s](); return; }
            console.log("RESULT NOTIFPOP " + (bad.length ? bad.join("; ") : "ok"));
            Qt.quit();
        }
    }
}
QML
log="$(cd "$tmp" && XDG_STATE_HOME="$tmp/state" QT_QPA_PLATFORM=offscreen timeout 60 quickshell -p "$tmp/shell.qml" 2>&1 | sed -E 's/\x1b\[[0-9;]*m//g')"
errors="$(printf '%s\n' "$log" | grep -E 'notchnotifpop/|notchnotif/' | grep -E 'is not a type|ReferenceError|TypeError|is not defined|unavailable|Unable to assign|Cannot assign|Cannot read' || true)"
fail=0
if [ -n "$errors" ]; then printf 'errors:\n%s\n' "$errors"; fail=1; fi
if ! printf '%s\n' "$log" | grep -q 'RESULT NOTIFPOP ok'; then
    printf '%s\n' "$log" | grep 'RESULT NOTIFPOP' || printf '%s\n' "$log" | tail -25
    fail=1
fi
o="$qs_root/qi/rosa/overlays"
grep -qF "'notif' /* YEMI-Shell: notif pop */" "$qs_root/qi/island-shelf/ActivityData.qml" \
  && grep -qF 'NotchNotifPop.NotifPop {' "$o/IslandBody.qml" \
  && grep -qF 'win.hub.dropNotif(); win.hub.dismiss() }' "$o/IslandWindow.qml" && grep -qF 'onNotifClear: { for (const e of win.hub.notifStack) NativeSettings.Waiting.read(' "$o/IslandWindow.qml" \
  && grep -qF '(body.wantW > 0 ? body.wantW : body.guessW) + 24 /* YEMI-Shell: notif pop */' "$o/IslandWindow.qml" \
  || { echo "rosa's island is not patched for the notification pop-up (run qi/tools/qi-yemi.py)"; fail=1; }
grep -qF "const destination='island'" "$qs_root/qi/ui/topbar/statusarea/notifcenter/NotifService.qml" \
  || { echo "notifications are not sent to rosa's island"; fail=1; }
grep -qF 'active: !rosaIsland.enabled' "$qs_root/qi/yemi/YemiShellRoot.qml" \
  || { echo "the corner banners still show with rosa's island"; fail=1; }
[ "$fail" = 0 ] && echo "PASS notifpop" || { echo "FAIL notifpop"; exit 1; }
