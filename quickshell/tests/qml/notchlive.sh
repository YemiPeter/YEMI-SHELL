#!/usr/bin/env bash
# The island's Live activities page (qi/yemi/notchlive/NotchLive.qml; owner, 2026-12-25): it loads against the
# real shell with sample activities (srcOverride: nothing real is paused or stopped), lists them most urgent
# first (layout B, the default), a tap opens a row into the full card and Back folds it; layout C shows the most
# urgent big and the others as small cards, and a tap on a small card makes it the big one; nothing running says
# so. Checks that rosa's page 11 is this page (patch rosalive). SHOT=<dir> saves pictures there.
#   bash quickshell/tests/qml/notchlive.sh        exit 0 = pass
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
import "qi/yemi/notchlive" as NL
import "qi/yemi/notchlive/notchlive.js" as L
ShellRoot {
    id: root
    property var busy: ({
        tray: 2, dnd: true,
        music: { has: true, playing: true, title: "Feel Good Inc.", artist: "Gorillaz", app: "Spotify", pos: 151, len: 222, art: "" },
        timer: { running: true, paused: false, firing: false, remainingMs: 760000, totalMs: 1500000, endsAt: Date.now() + 760000 },
        recording: { on: true, time: "0:42" },
        meeting: { title: "Team sync", when: "in 8 min", progress: 0.7, link: "https://meet.example/x" },
        focus: { on: true, running: true, phase: "work", remainingMs: 1080000, totalMs: 1500000, cycles: 1 },
        awake: { on: true, minutesLeft: 45 }
    })
    FloatingWindow {
        implicitWidth: L.WIDTH; implicitHeight: L.HEIGHT
        color: "#17181b"
        Rectangle { id: shot; width: L.WIDTH; height: L.HEIGHT; color: "#17181b"
            NL.NotchLive { id: page; x: 22; y: 16; width: L.WIDTH - 44; height: L.HEIGHT - 44; srcOverride: root.busy }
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
            if (page.look !== "list") bad.push("default look " + page.look);
            if (JSON.stringify(page.ids.slice(0, 3)) !== JSON.stringify(["rec", "meeting", "timer"])) bad.push("order " + page.ids);
            if (!find(page, "liveRow-timer")) bad.push("no timer row");
        },
        () => snap("live-list"),
        () => page.listView.open("timer", 96),
        () => {},
        () => {
            var h = find(page, "liveOpen");
            if (!h || !h.visible || h.item.id !== "timer") bad.push("timer did not open");
            if (find(page, "liveHeroBig").text !== "12:40") bad.push("big " + find(page, "liveHeroBig").text);
            if (!find(page, "liveHeroKey-pause")) bad.push("no pause key on the open card");
        },
        () => snap("live-open"),
        () => find(page, "liveBack").pressed(),
        () => {},
        () => { if (page.listView.openId !== "" || !find(page, "liveRows").visible) bad.push("back did not return"); page.lookOverride = "hero"; },
        () => {
            if (page.heroView.bigId !== "rec") bad.push("big " + page.heroView.bigId);
            if (!find(page, "liveChip-music")) bad.push("no music chip");
            if (find(page, "liveChip-rec")) bad.push("the big one is also a chip");
        },
        () => snap("live-hero"),
        () => { page.heroView.chosen = "music"; },
        () => {
            if (page.heroView.bigId !== "music" || find(page, "liveBig").item.id !== "music") bad.push("tap did not switch the big card");
            if (!find(page, "liveChip-rec")) bad.push("rec not back among the chips");
        },
        () => snap("live-hero-music"),
        () => { page.srcOverride = ({}); },
        () => { if (page.list.length !== 0) bad.push("not empty"); snap("live-empty"); page.lookOverride = ""; }
    ]
    Timer {
        interval: 450; running: true; repeat: true
        onTriggered: {
            var s = step++;
            if (s < steps.length) { steps[s](); return; }
            console.log("RESULT NOTCHLIVE " + (bad.length ? bad.join("; ") : "ok"));
            Qt.quit();
        }
    }
}
QML
log="$(cd "$tmp" && XDG_STATE_HOME="$tmp/state" QT_QPA_PLATFORM=offscreen timeout 60 quickshell -p "$tmp/shell.qml" 2>&1 | sed -E 's/\x1b\[[0-9;]*m//g')"
errors="$(printf '%s\n' "$log" | grep -E 'notchlive/' | grep -E 'is not a type|ReferenceError|TypeError|is not defined|unavailable|Unable to assign|Cannot assign|Cannot read' || true)"
fail=0
if [ -n "$errors" ]; then printf 'errors:\n%s\n' "$errors"; fail=1; fi
if ! printf '%s\n' "$log" | grep -q 'RESULT NOTCHLIVE ok'; then
    printf '%s\n' "$log" | grep 'RESULT NOTCHLIVE' || printf '%s\n' "$log" | tail -25
    fail=1
fi
d="$qs_root/qi/rosa/overlays/IslandDashboard.qml"
grep -qF 'YEMI-Shell: Live activities page' "$d" && [ "$(grep -c 'panel.page===11' "$d")" -ge 3 ] \
  || { echo "rosa is not patched for the Live activities page (run qi/tools/qi-yemi.py)"; fail=1; }
[ "$fail" = 0 ] && echo "PASS notchlive" || { echo "FAIL notchlive"; exit 1; }
