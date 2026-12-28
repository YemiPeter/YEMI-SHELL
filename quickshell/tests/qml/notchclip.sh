#!/usr/bin/env bash
# The island's Clipboard page (qi/yemi/notchclip/NotchClip.qml; owner, 2026-12-25): it loads against the real
# shell with sample clips (no clipboard history read), shows the board (layout C, the default): the pinned
# clip on the wide card, the others as tiles; filters and search narrow it; a copy marks the clip "Copied";
# the row (layout A) shows every clip as a card; nothing matching says so; Clear all needs two taps. Checks that rosa's page 7 is this
# page (patch rosaclipboard). SHOT=<dir> saves pictures there.
#   bash quickshell/tests/qml/notchclip.sh        exit 0 = pass
set -u
here="$(cd "$(dirname "$0")" && pwd)"
qs_root="$(cd "$here/../.." && pwd)"
tmp="$(mktemp -d)"
. "$(dirname "$0")/throwaway-home.inc"
trap 'rm -rf "${tmp:?}"' EXIT
cp -a "$qs_root/." "$tmp/"
mkdir -p "$tmp/state"
# a solid sample picture for the picture clip
magick -size 320x200 gradient:"#4a7bb7"-"#7c5a3c" "$tmp/sample.png" 2>/dev/null || cp "$qs_root/qi/assets/pngs/ai-full.png" "$tmp/sample.png"
cat > "$tmp/shell.qml" <<'QML'
import QtQuick
import Quickshell
import "qi/yemi/notchclip" as NC
import "qi/yemi/notchclip/notchclip.js" as X
ShellRoot {
    id: root
    readonly property double t0: Date.now() / 1000
    function c(path, kind, text, mins, more) {
        var o = { path: "/tmp/clip/" + path, kind: kind, text: text, image: "", pinned: false, favorite: false, tags: [], sourceApp: "", added: t0 - mins * 60 };
        for (var k in (more || {})) o[k] = more[k];
        return o;
    }
    property var clips: [
        c("1.txt", "text", "Meet at 7 by the north gate, bring the tickets", 1, { pinned: true, sourceApp: "Discord" }),
        c("2.txt", "color", "#7c5cff", 4, { favorite: true, sourceApp: "Colour picker" }),
        c("3.txt", "link", "https://github.com/YemiPeter/YEMI-SHELL", 9, { sourceApp: "Firefox" }),
        c("4.txt", "text", "function clock(ms) {\n  return Math.floor(ms / 1000)\n}", 15),
        c("5.png", "image", "", 22, { image: Qt.resolvedUrl("sample.png"), sourceApp: "Screenshot" }),
        c("6.txt", "color", "#ffb86b", 60),
        c("7.txt", "text", "Order #48213 · arrives Friday", 120, { sourceApp: "Mail" })
    ]
    FloatingWindow {
        implicitWidth: X.WIDTH; implicitHeight: X.HEIGHT
        color: "#17181b"
        Rectangle { id: shot; width: X.WIDTH; height: X.HEIGHT; color: "#17181b"
            NC.NotchClip { id: page; x: 22; y: 16; width: X.WIDTH - 44; height: X.HEIGHT - 44; clips: root.clips }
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
            if (page.look !== "board") bad.push("default look " + page.look);
            if (!find(page, "clipPin-/tmp/clip/1.txt")) bad.push("pinned clip not on the pinned card");
            if (find(page, "clipTile-/tmp/clip/1.txt")) bad.push("pinned clip also a tile");
            if (!find(page, "clipTile-/tmp/clip/5.png")) bad.push("no picture tile");
            if (find(page, "clipGrid").count !== 6) bad.push("tiles " + find(page, "clipGrid").count);
        },
        () => snap("clip-board"),
        () => { page.category = "color"; },
        () => { if (page.shown.length !== 2) bad.push("colours " + page.shown.length); page.category = "code"; },
        () => { if (page.shown.length !== 1) bad.push("code " + page.shown.length); page.category = "all"; page.query = "firefox"; },
        () => { if (page.shown.length !== 1) bad.push("search " + page.shown.length); page.query = ""; page.copiedPath = "/tmp/clip/2.txt"; },
        () => snap("clip-copied"),
        () => { page.copiedPath = ""; page.lookOverride = "row"; },
        () => { if (find(page, "clipRow").count !== 7) bad.push("row cards " + find(page, "clipRow").count); if (find(page, "clipBoardLook").visible) bad.push("board shows in the row look"); },
        () => snap("clip-row"),
        () => { page.query = "nothing like this"; },
        () => { if (page.shown.length !== 0) bad.push("no-match"); snap("clip-empty"); },
        () => { page.query = ""; page.lookOverride = ""; },
        // Clear all: the first tap only arms it (these sample paths are not in the real history, so the
        // backend refuses them; nothing real is removed)
        () => { if (!find(page, "clipClearAll") || !find(page, "clipClearAll").visible) bad.push("no Clear all"); page.clearAll(); },
        () => { if (!page.clearArmed) bad.push("first tap did not arm"); snap("clip-clear-armed"); },
        () => { page.clearAll(); if (page.clearArmed) bad.push("second tap left it armed"); }
    ]
    Timer {
        interval: 500; running: true; repeat: true
        onTriggered: {
            var s = step++;
            if (s < steps.length) { steps[s](); return; }
            console.log("RESULT NOTCHCLIP " + (bad.length ? bad.join("; ") : "ok"));
            Qt.quit();
        }
    }
}
QML
log="$(cd "$tmp" && XDG_STATE_HOME="$tmp/state" QT_QPA_PLATFORM=offscreen timeout 60 quickshell -p "$tmp/shell.qml" 2>&1 | sed -E 's/\x1b\[[0-9;]*m//g')"
errors="$(printf '%s\n' "$log" | grep -E 'notchclip/' | grep -E 'is not a type|ReferenceError|TypeError|is not defined|unavailable|Unable to assign|Cannot assign|Cannot read' || true)"
fail=0
if [ -n "$errors" ]; then printf 'errors:\n%s\n' "$errors"; fail=1; fi
if ! printf '%s\n' "$log" | grep -q 'RESULT NOTCHCLIP ok'; then
    printf '%s\n' "$log" | grep 'RESULT NOTCHCLIP' || printf '%s\n' "$log" | tail -25
    fail=1
fi
d="$qs_root/qi/rosa/overlays/IslandDashboard.qml"
grep -qF 'YEMI-Shell: Clipboard page' "$d" && grep -qF 'panel.page===7' "$d" && [ "$(grep -c 'panel.page===7' "$d")" -ge 3 ] \
  || { echo "rosa is not patched for the Clipboard page (run qi/tools/qi-yemi.py)"; fail=1; }
[ "$fail" = 0 ] && echo "PASS notchclip" || { echo "FAIL notchclip"; exit 1; }
