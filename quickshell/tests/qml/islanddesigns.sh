#!/usr/bin/env bash
# Settings → Dynamic Island, "Island designs" (qi/yemi/settingspages/IslandDesignsCard.qml; owner's pick, 2026-12-27: a list
# that opens), against stand-in settings: 13 lines each with a picture; a tap opens one line at a time; since 2026-12-30 what the closed
# island shows has one design (On or Off), and how a message arrives three; a tap on a picture writes that setting only; Off is written and shown (a notification has none); every design of every line draws; closed
# lines let their design go and keep a still picture; the open line moves only while the window is in front.
# Also checks the page uses the card. SHOT=<dir> saves pictures.
#   bash quickshell/tests/qml/islanddesigns.sh        exit 0 = pass
set -u
here="$(cd "$(dirname "$0")" && pwd)"
qs_root="$(cd "$here/../.." && pwd)"
tmp="$(mktemp -d)"
. "$(dirname "$0")/throwaway-home.inc"
trap 'rm -rf "${tmp:?}"' EXIT
mkdir -p "$tmp/qi/yemi"
cp -r "$qs_root/look" "$tmp/look"
cp -r "$qs_root/qi/yemi/settingspages" "$qs_root/qi/yemi/notchwidgets" "$qs_root/qi/yemi/notchrest" "$qs_root/qi/yemi/notchcontrols" "$qs_root/qi/yemi/notchnotif" "$qs_root/qi/yemi/notchshow" "$qs_root/qi/yemi/notchbot" "$qs_root/qi/yemi/notchsize" "$qs_root/qi/yemi/notchbt" "$qs_root/qi/yemi/notchwifi" "$qs_root/qi/yemi/barpanel" "$qs_root/qi/yemi/notchface" "$qs_root/qi/yemi/notchnet" "$tmp/qi/yemi/"
cp "$qs_root/qi/yemi/islandstyle.js" "$tmp/qi/yemi/"
cp -r "$here/fakes/singletons" "$tmp/singletons"
cat > "$tmp/shell.qml" <<'QML'
import QtQuick
import Quickshell
import "qi/yemi/settingspages" as SP
import "qi/yemi/settingspages/islanddesigns.js" as D
import "singletons" as S
ShellRoot {
    id: root
    QtObject { id: cfg; property string mode: "island"; function s(n) { return n === "surfaceMode" ? mode : undefined } }
    FloatingWindow {
        implicitWidth: 760; implicitHeight: 1180; color: "#17181b"
        Rectangle { id: shot; width: 760; height: 1180; color: "#17181b"
            SP.IslandDesignsCard { id: card; x: 22; y: 22; width: 716; config: cfg; front: false } }
    }
    function find(item, name) {
        if (!item) return null;
        if (item.objectName === name) return item;
        var kids = item.children || [];
        for (var i = 0; i < kids.length; i++) { var x = find(kids[i], name); if (x) return x; }
        return null;
    }
    function tap(item) { if (!item) { bad.push("nothing to tap at step " + step); return } for (var i = 0; i < item.data.length; i++) if (String(item.data[i]).indexOf("TapHandler") >= 0) { item.data[i].tapped(null, Qt.LeftButton); return } bad.push("no tap on " + item.objectName) }
    function line(k) { return find(card, "line-" + k) }
    function snap(n, then) { var s = Quickshell.env("SHOT"); if (s) shot.grabToImage(r => { r.saveToFile(s + "/" + n + ".png"); if (then) then() }); else if (then) then() }
    function drawn(p, who) {
        if (!p) { bad.push("no preview: " + who); return }
        if (!p.shot) bad.push("no still picture: " + who);
        if (p.natW < 60) bad.push("nothing drawn: " + who + " " + p.natW);
        if (p.live !== p.moving) bad.push("the design is " + (p.live ? "still running" : "not running") + ": " + who);
    }
    property var bad: []
    property int step: 0
    property var steps: [
        () => { for (var r of D.ROWS) { if (!line(r.kind)) bad.push("no line " + r.kind); else drawn(find(line(r.kind), "inUse"), r.kind) }
                snap("designs-closed"); tap(find(line("timer"), "head")) },
        () => { if (card.openKind !== "timer") bad.push("a tap did not open Timer");
                drawn(find(find(line("timer"), "tile-ring"), "preview"), "timer"); if (D.ROWS[1].designs.length !== 1) bad.push("Timer has more than one design");
                if (!find(line("timer"), "tile-ring").on) bad.push("On is not lit");
                tap(find(line("timer"), "off")) },
        () => { if (S.Flags.islandRestTimer !== "off") bad.push("Off was not written: " + S.Flags.islandRestTimer);
                if (S.Flags.islandRestPomodoro !== "ring" || S.Flags.islandRestStopwatch !== "ring") bad.push("another setting changed too");
                if (find(line("timer"), "tile-ring").on) bad.push("On is still lit");
                tap(find(line("timer"), "tile-ring")); if (S.Flags.islandRestTimer !== "ring") bad.push("On was not written");
                snap("designs-timer"); card.front = true },
        () => { drawn(find(find(line("timer"), "tile-ring"), "preview"), "timer in front");
                if (!find(find(line("timer"), "tile-ring"), "preview").moving) bad.push("the open line does not move in front");
                if (find(line("pomodoro"), "inUse").live) bad.push("a closed line is running");
                card.front = false; tap(find(line("pomodoro"), "head")) },
        () => { if (card.openKind !== "pomodoro" || find(line("timer"), "tile-ring")) bad.push("two lines are open");
                snap("designs-pomodoro"); tap(find(line("pomodoro"), "off")) },
        () => { if (S.Flags.islandRestPomodoro !== "off") bad.push("Off was not written");
                tap(find(line("pomodoro"), "head")) },
        () => { if (card.openKind !== "") bad.push("a second tap did not close the line");
                if (find(line("pomodoro"), "inUse").visible) bad.push("a picture shows for a design that is off");
                tap(find(line("notif"), "head")) },
        () => { if (find(line("notif"), "off").visible) bad.push("a notification can be turned off here");
                snap("designs-notif"); tap(find(line("notif"), "tile-stack")) },
        () => { if (S.Flags.islandNotifPop !== "stack") bad.push("Stack was not written");
                cfg.mode = "notch"; card.width = 486 /* as on the real page */; root.sweep = 0; card.openKind = D.ROWS[0].kind }
    ]
    property int sweep: -1
    function finish() { console.log("RESULT ISLANDDESIGNS " + (bad.length ? bad.join("; ") : "ok")); Qt.quit() }
    Timer { interval: 900; running: true; repeat: true; onTriggered: {
        if (root.sweep >= 0) {      // every design of every line, joined to the top edge
            var r = D.ROWS[root.sweep]; for (var d of r.designs) if (find(line(r.kind), "tile-" + d[0]).width < 130) bad.push("too small to see: " + r.kind + " " + d[0]);
            for (d of r.designs) drawn(find(find(line(r.kind), "tile-" + d[0]), "preview"), r.kind + " " + d[0]);
            root.sweep++; var last = root.sweep >= D.ROWS.length; if (last) stop();
            snap("sweep-" + r.kind, () => { if (last) end.start(); else card.openKind = D.ROWS[root.sweep].kind }); return }
        root.steps[root.step++]() } }
    Timer { id: end; interval: 500; onTriggered: root.finish() }
}
QML
log="$(cd "$tmp" && QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=rhi QSG_RHI_BACKEND=opengl QT_OPENGL=es2 timeout 90 quickshell -p "$tmp/shell.qml" 2>&1 | sed -E 's/\x1b\[[0-9;]*m//g')"
fail=0
errors="$(printf '%s\n' "$log" | grep -E 'look/|settingspages/|notchrest/|notchshow/' | grep -E 'is not a type|ReferenceError|TypeError|is not defined|unavailable|Unable to assign|Cannot assign|Cannot read|non-existent|cannot begin|Binding loop' || true)"
if [ -n "$errors" ]; then printf 'errors:\n%s\n' "$errors" | head; fail=1; fi
if ! printf '%s\n' "$log" | grep -q 'RESULT ISLANDDESIGNS ok'; then
    printf '%s\n' "$log" | grep 'RESULT ISLANDDESIGNS' || printf '%s\n' "$log" | tail -20
    fail=1
fi
grep -qF 'YemiCards.IslandDesignsCard { Layout.fillWidth: true; visible: root.islandOn; config: Rosa.IslandConfig }' "$qs_root/qi/ui/settings/pages/RosaPage.qml" \
  || { echo "the Dynamic Island page does not use the Island designs card (run qi/tools/qi-yemi.py)"; fail=1; }
[ "$fail" = 0 ] && echo "PASS islanddesigns" || { echo "FAIL islanddesigns"; exit 1; }
