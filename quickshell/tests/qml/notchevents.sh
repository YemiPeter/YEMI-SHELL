#!/usr/bin/env bash
# The island's small pop-ups (qi/yemi/notchevents/NotchEvent.qml; owner, 2026-12-26) against the real shell with
# sample activities only (nothing is copied, dialled or stopped): pills for copied, caps lock, keyboard layout,
# workspace numbers, sound output and Do not disturb; cards for a call (Decline / Accept), timer, recording,
# command, device battery and weather. Checks rosa's island uses it (patch rosaevents*).
# SHOT=<dir> saves a sheet of every pop-up there.
#   bash quickshell/tests/qml/notchevents.sh        exit 0 = pass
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
import "qi/yemi/notchevents" as NE
ShellRoot {
    id: root
    readonly property var pills: [
        { kind: "clip", title: "Clipboard", label: "npm run build" },
        { kind: "caps", title: "Activity", label: "Caps Lock" },
        { kind: "keys", title: "Keyboard", label: "FR" },
        { kind: "desk", title: "Workspace", label: "Code" },
        { kind: "route", title: "Audio output", label: "AirPods Pro" },
        { kind: "focus", title: "Focus on", label: "Focus on" },
        { kind: "focus", title: "Focus off", label: "Focus off" }
    ]
    readonly property var cards: [
        { kind: "call", title: "Activity" },
        { kind: "timer", title: "Tea", label: "4:12", value: "4:12", action: "pause" },
        { kind: "record", title: "2:14", label: "2:14", subtitle: "Screen Recording", action: "stop" },
        { kind: "cmd", title: "cargo build --release", label: "cargo build --release", subtitle: "Completed", status: "completed" },
        { kind: "peri", title: "Device", label: "MX Master 3S", value: "12%", fraction: 0.12 },
        { kind: "weather", title: "Weather", label: "Rain in 20 min" },
        { kind: "route", title: "Audio output", label: "AirPods Pro" },
        { kind: "away", title: "Activity", label: "9 new while you were away" },
        { kind: "updates", title: "Activity", label: "12 updates ready" }
    ]
    FloatingWindow {
        implicitWidth: 860; implicitHeight: 800
        color: "#17181b"
        Rectangle {
            id: shot; width: 860; height: 800; color: "#17181b"
            Column {
                x: 12; y: 12; spacing: 8
                Repeater {
                    id: pillList
                    model: root.pills
                    Rectangle {
                        required property var modelData
                        property alias ev: e
                        width: e.preferredCompactWidth; height: 40; radius: 20; color: "#1c1d21"
                        NE.NotchEvent { id: e; anchors.fill: parent; activity: parent.modelData; deskNow: 3; dndOn: parent.modelData.label !== "Focus off" }
                    }
                }
            }
            NE.ShotPop { id: shotPop; x: 12; y: 620; width: 400; height: wantH; path: "/home/u/Pictures/Screenshots/shot.png"
                         run: (cmd) => root.ran.push(cmd.join(" ")); onDismissed: root.shotDone++ }
            Column {
                x: 430; y: 12; spacing: 10
                Repeater {
                    id: cardList
                    model: root.cards
                    NE.NotchEvent {
                        required property var modelData
                        width: 400 - 24; height: implicitHeight
                        presentation: "expanded"; activity: modelData; deskNow: 3
                        call: ({ name: "Ade Bello", app: "Discord" })
                        onAction: (name, value) => root.acts.push(modelData.kind + ":" + name)
                    }
                }
            }
        }
    }
    property var acts: []
    property var ran: []
    property int shotDone: 0
    function find(item, name) {
        if (!item) return null;
        if (item.objectName === name) return item;
        var kids = item.children || [];
        for (var i = 0; i < kids.length; i++) { var f = find(kids[i], name); if (f) return f; }
        return null;
    }
    function pill(i) { return pillList.itemAt(i).ev; }
    function card(i) { return cardList.itemAt(i); }
    function snap(name) { var d = Quickshell.env("SHOT"); if (d) shot.grabToImage(r => r.saveToFile(d + "/" + name + ".png")); }
    property var bad: []
    property int step: 0
    property var steps: [
        () => {
            var want = ["Copied · npm run build", "Caps lock on", "Keyboard · FR", "", "Now playing on · AirPods Pro", "Do not disturb on"];
            for (var i = 0; i < want.length; i++) {
                if (i === 3) continue;
                var t = find(pill(i), "eventPillText").text;
                if (t !== want[i]) bad.push("pill " + i + " " + t);
                if (!(pill(i).preferredCompactWidth > 60 && pill(i).preferredCompactWidth < 330)) bad.push("pill width " + i + " " + pill(i).preferredCompactWidth);
            }
            var now = find(pill(3), "eventDeskNow");
            if (!now || now.children[0].text !== "3 · Code") bad.push("workspace " + (now ? now.children[0].text : "none"));
            if (find(card(0), "eventMain").text !== "Ade Bello" || find(card(0), "eventSub").text !== "Incoming · Discord") bad.push("call words");
            if (find(card(2), "eventMain").text !== "2:14" || find(card(2), "eventKey").text !== "Stop") bad.push("record card");
            if (find(card(1), "eventKey").text !== "Pause") bad.push("timer key");
            if (find(card(3), "eventSub").text !== "Completed") bad.push("cmd sub");
            if (!find(card(4), "eventCharge").visible) bad.push("device charge bar");
            if (find(card(5), "eventKey").text !== "Weather") bad.push("weather key");
            if (card(1).implicitHeight !== 64 || card(1).wantW !== 400) bad.push("card size");
        },
        () => {
            NE.EventMemory.awayList = [{ app: "WhatsApp", count: 4 }, { app: "Discord", count: 3 }, { app: "Mail", count: 2 }];
            NE.EventMemory.held = 3; NE.EventMemory.updateLine = "linux, mesa, firefox +9";
            if (find(pill(6), "eventPillText").text !== "Do not disturb off · 3 held back") bad.push("held " + find(pill(6), "eventPillText").text);
            if (find(card(6), "eventSub").text !== "Now playing on" || find(card(6), "eventMain").text !== "AirPods Pro") bad.push("route card");
            if (find(card(6), "eventSwitchBack").visible) bad.push("switch back with nothing to go back to");
            if (find(card(1), "eventPlusMinute").visible) bad.push("+1 min with no timer running");
            if (find(shotPop, "shotWhere").text !== "Saved to Screenshots") bad.push("shot where");
            shotPop.copy(); shotPop.edit(); shotPop.openFolder();
            if (find(card(7), "eventMain").text !== "Welcome back · 9 new") bad.push("away main " + find(card(7), "eventMain").text);
            if (!find(card(7), "eventAway").visible || find(card(7), "eventKey").text !== "Open") bad.push("away pills or key");
            if (find(card(8), "eventKey").text !== "Update" || find(card(8), "eventSub").text !== "linux, mesa, firefox +9") bad.push("updates card");
            if (root.shotDone !== 3) bad.push("shot keys did not close it " + root.shotDone);
            if (!root.ran[0].includes("wl-copy --type image/png") || !root.ran[1].includes("satty") || !root.ran[2].endsWith("/scripts/open-with.py /home/u/Pictures/Screenshots")) bad.push("shot commands " + root.ran.join(" | "));
        },
        () => snap("events"),
    ]
    Timer {
        interval: 400; running: true; repeat: true
        onTriggered: {
            var s = step++;
            if (s < steps.length) {
                try { steps[s](); } catch (e) { bad.push("step " + s + ": " + e); }
                return;
            }
            console.log("RESULT NOTCHEVENTS " + (bad.length ? bad.join("; ") : "ok"));
            Qt.quit();
        }
    }
}
QML
log="$(cd "$tmp" && XDG_STATE_HOME="$tmp/state" QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=rhi QSG_RHI_BACKEND=opengl QT_OPENGL=es2 timeout 60 quickshell -p "$tmp/shell.qml" 2>&1 | sed -E 's/\x1b\[[0-9;]*m//g')"
errors="$(printf '%s\n' "$log" | grep -E 'notchevents/' | grep -E 'is not a type|ReferenceError|TypeError|is not defined|unavailable|Unable to assign|Cannot assign|Cannot read' || true)"
fail=0
if [ -n "$errors" ]; then printf 'errors:\n%s\n' "$errors"; fail=1; fi
if ! printf '%s\n' "$log" | grep -q 'RESULT NOTCHEVENTS ok'; then
    printf '%s\n' "$log" | grep 'RESULT NOTCHEVENTS' || printf '%s\n' "$log" | tail -25
    fail=1
fi
o="$qs_root/qi/rosa/overlays"
grep -qF "NotchEvents.NotchEvent{id:eventSurface" "$o/IslandPill.qml" \
  && grep -qF "if(name==='accept'){body.callAccept();return}" "$o/IslandBody.qml" \
  && grep -qF 'Math.max(64, body.want + 24) /* YEMI-Shell: events */' "$o/IslandWindow.qml" \
  || { echo "rosa's island is not patched for the pop-ups (run qi/tools/qi-yemi.py)"; fail=1; }
[ "$fail" = 0 ] && echo "PASS notchevents" || { echo "FAIL notchevents"; exit 1; }
