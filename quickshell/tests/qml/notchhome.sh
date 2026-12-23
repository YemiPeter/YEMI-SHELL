#!/usr/bin/env bash
# Rosa's NotchBar-style Home (qi/yemi/notchhome/NotchHome.qml; docs/ISLAND-DASHBOARD.md): it loads, and
# step 1's top row is there: the Home tab (selected, with its name), the reveal arrow and an empty body;
# step 2's smart reveal works: Settings and Stats hide at rest, come out one by one (nearest the arrow
# first) when the cursor is near, tuck back in when it leaves, a click on the arrow pins them out, and
# closing the dashboard resets it; step 3's left column: now playing (placeholder, then a fake player's
# title and artist, play/pause reaching it) and the month calendar (this month, today circled, a dot under
# an event day, month arrows, back to this month on close). (The battery pill only shows on a machine with a battery.) Also checks that
# rosa's dashboard is patched to use it.
#   bash quickshell/tests/qml/notchhome.sh        exit 0 = pass
set -u
here="$(cd "$(dirname "$0")" && pwd)"
qs_root="$here/../.."
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
mkdir -p "$tmp/qi/yemi"
cp -r "$qs_root/qi/yemi/notchhome" "$tmp/qi/yemi/notchhome"
# Fakes of the shell services the left column reads (Players, the pill's Events).
cp -r "$here/fakes/." "$tmp/" 2>/dev/null || true

cat > "$tmp/shell.qml" <<'QML'
import QtQuick
import Quickshell
import "qi/yemi/notchhome"
import "services" as FakeSvc
import "modules/pill/Singletons" as FakePill
ShellRoot {
    FloatingWindow {
        implicitWidth: 860; implicitHeight: 400
        NotchHome { id: home; anchors.fill: parent }
    }
    function find(item, name) {
        if (!item) return null;
        if (item.objectName === name) return item;
        var kids = item.children || [];
        for (var i = 0; i < kids.length; i++) { var f = find(kids[i], name); if (f) return f; }
        return null;
    }
    function texts(item, out) {
        if (!item) return out;
        if (typeof item.text === "string") out.push(item.text);
        var kids = item.children || [];
        for (var i = 0; i < kids.length; i++) texts(kids[i], out);
        return out;
    }
    property var bad: []
    readonly property var months: ["January","February","March","April","May","June","July","August","September","October","November","December"]
    QtObject {
        id: fakePlayer
        property string trackTitle: "Midnight City"
        property var trackArtist: "M83"
        property string trackArtUrl: ""
        property bool isPlaying: false
        property string identity: "Fake"
        function togglePlaying() { isPlaying = !isPlaying }
        function previous() {}
        function next() {}
    }
    property int phase: 0
    function slotShown(n) { var x = find(home, n + "Slot"); return !!x && x.shown === true; }
    Timer {
        id: step; interval: 900; running: true; repeat: true
        onTriggered: {
            if (phase === 0) {
                ["notchTabs", "notchTabHome", "notchChecks", "notchBattery", "notchSettings", "notchStats", "notchReveal",
                 "notchNearZone", "notchBody"].forEach(function (n) { if (!find(home, n)) bad.push("missing " + n); });
                if (texts(find(home, "notchTabHome"), []).indexOf("Home") < 0) bad.push("Home tab has no name");
                if (home.activeTab !== "home") bad.push("Home is not selected");
                if (!find(home, "notchBody")) bad.push("no body");
                // At rest: Settings and Stats tucked behind the arrow.
                if (slotShown("notchSettings") || slotShown("notchStats")) bad.push("hidden buttons show at rest");
                // Cursor near: they come out, Settings (nearest the arrow) first.
                home.near = true;
                phase = 1; step.interval = 60;
            } else if (phase === 1) {
                // ~60 ms in: Settings out, Stats not yet (one by one).
                if (!(slotShown("notchSettings") && !slotShown("notchStats"))) bad.push("not one by one: settings=" + slotShown("notchSettings") + " stats=" + slotShown("notchStats") + " level=" + home.revealLevel);
                phase = 2; step.interval = 600;
            } else if (phase === 2) {
                if (!slotShown("notchSettings") || !slotShown("notchStats")) bad.push("not all out when near");
                if (Math.abs(find(home, "notchReveal").glyphRotation - 180) > 0.1) bad.push("arrow did not turn");
                // Cursor gone: they tuck back in. Then the arrow pins them out.
                home.near = false;
                phase = 3;
            } else if (phase === 3) {
                if (slotShown("notchSettings") || slotShown("notchStats")) bad.push("did not tuck back in");
                find(home, "notchReveal").activated();
                phase = 4;
            } else if (phase === 4) {
                if (!home.pinned || !slotShown("notchSettings") || !slotShown("notchStats")) bad.push("arrow click did not pin them out");
                // Closing the dashboard (the page hides) resets it.
                home.visible = false; home.visible = true;
                if (home.pinned || home.revealLevel !== 0) bad.push("closing did not reset the reveal: pinned=" + home.pinned + " near=" + home.near + " level=" + home.revealLevel);
                // ...and the reveal still works after a close.
                home.near = true;
                phase = 5; step.interval = 600;
            } else if (phase === 5) {
                if (!slotShown("notchSettings") || !slotShown("notchStats")) bad.push("reveal broken after a close");
                // ---- Step 3: left column ----
                ["notchLeft", "notchNowPlaying", "notchWave", "notchPrev", "notchPlay", "notchNext", "notchCalendar",
                 "notchMonthTitle", "notchMonthGrid", "notchMonthPrev", "notchMonthNext", "notchToday"]
                    .forEach(function (n) { if (!find(home, n)) bad.push("missing " + n); });
                if (find(home, "notchTrackTitle").text !== "Nothing playing") bad.push("no player: title is " + find(home, "notchTrackTitle").text);
                var now = new Date();
                if (find(home, "notchMonthTitle").text !== months[now.getMonth()] + " " + now.getFullYear()) bad.push("calendar not on this month: " + find(home, "notchMonthTitle").text);
                if (!find(home, "notchToday")) bad.push("today not circled");
                // A fake player and an event today + 2 days.
                FakeSvc.Players.active = fakePlayer;
                var d = new Date(now.getFullYear(), now.getMonth(), Math.min(now.getDate() + 2, 27));
                var iso = d.getFullYear() + "-" + ("0" + (d.getMonth() + 1)).slice(-2) + "-" + ("0" + d.getDate()).slice(-2);
                FakePill.Events.events = [{ date: iso }];
                phase = 6; step.interval = 300;
            } else if (phase === 6) {
                if (find(home, "notchTrackTitle").text !== "Midnight City") bad.push("title not the player's: " + find(home, "notchTrackTitle").text);
                if (find(home, "notchTrackArtist").text !== "M83") bad.push("artist not the player's");
                if (!find(home, "notchEventDot")) bad.push("no dot under the event day");
                find(home, "notchPlay").children.forEach(function () {});
                fakePlayer.togglePlaying();
                if (!home.playing) bad.push("play/pause did not reach the player");
                // Month arrows move the calendar; closing brings it back to this month.
                home.stepMonth(1);
                var t1 = find(home, "notchMonthTitle").text;
                home.visible = false; home.visible = true;
                var now2 = new Date();
                if (t1 === find(home, "notchMonthTitle").text) bad.push("month arrow did nothing");
                if (find(home, "notchMonthTitle").text !== months[now2.getMonth()] + " " + now2.getFullYear()) bad.push("closing did not return to this month");
                console.log("RESULT NOTCHHOME " + (bad.length ? "bad " + bad.join("; ") : "ok"));
                Qt.quit();
            }
        }
    }
}
QML
log="$(cd "$tmp" && QT_QPA_PLATFORM=offscreen timeout 30 quickshell -p "$tmp/shell.qml" 2>&1 | sed -E 's/\x1b\[[0-9;]*m//g')"
errors="$(printf '%s\n' "$log" | grep -E 'is not a type|ReferenceError|TypeError|is not defined|Type .* unavailable|failed to load|Unable to assign|Cannot assign' || true)"
if [ -n "$errors" ]; then printf '%s\n' "$errors"; echo "DONE bad=1 (load errors)"; exit 1; fi
if ! printf '%s\n' "$log" | grep -q 'RESULT NOTCHHOME ok'; then
    printf '%s\n' "$log" | grep 'RESULT NOTCHHOME' || printf '%s\n' "$log" | tail -15
    echo "DONE bad=1"; exit 1
fi
dash="$qs_root/qi/rosa/overlays/IslandDashboard.qml"
for want in 'NotchHome.NotchHome' 'QsSingletons.Flags.islandDashboard ? notchHome:overview' 'attachedNotch:QsSingletons.Flags.islandDashboard ||'; do
    grep -qF "$want" "$dash" || { echo "rosa dashboard is not patched: missing $want (run qi/tools/qi-yemi.py)"; echo "DONE bad=1"; exit 1; }
done
# Regression (2026-12-23): a second `visible:` on rosa's floating buttons made the whole dashboard fail
# to load ("Property value set multiple times"), which took the Mac style down. One binding only.
nav="$(awk '/id:navigation$/{f=1} f&&/HoverHandler/{exit} f' "$dash" | grep -c 'visible:' || true)"
[ "$nav" = "1" ] || { echo "rosa's navigation item sets visible $nav times (must be 1)"; echo "DONE bad=1"; exit 1; }
echo "DONE bad=0"
