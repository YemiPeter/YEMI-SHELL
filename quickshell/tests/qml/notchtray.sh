#!/usr/bin/env bash
# The island's File tray (qi/yemi/notchtray/NotchTray.qml; owner, 2026-12-25): it loads against the real shell
# and rosa's real tray backend in a throwaway home (never the owner's tray), takes six sample files (a photo,
# a PDF, a folder, notes, a video, a ZIP), shows B (the chosen file big) by default, picks a file, pins it
# through the backend, switches to A (shelf) and C (list) through Flags.islandTrayLook (in a throwaway state
# folder), and removes a file. Checks that rosa's page 6 is this page (patch rosatray). SHOT=<dir> saves a
# picture of each look there.
#   bash quickshell/tests/qml/notchtray.sh        exit 0 = pass
set -u
here="$(cd "$(dirname "$0")" && pwd)"
qs_root="$(cd "$here/../.." && pwd)"
tmp="$(mktemp -d)"
. "$(dirname "$0")/throwaway-home.inc"
trap 'rm -rf "${tmp:?}"' EXIT
cp -a "$qs_root/." "$tmp/"
mkdir -p "$tmp/state" "$tmp/home/files/island-design"
f="$tmp/home/files"
magick -size 640x480 gradient:"#ffb347"-"#5f3dc4" "$f/Beach sunset.jpg" 2>/dev/null || cp "$qs_root/qi/assets/control-gallery/category-all.png" "$f/Beach sunset.jpg"
printf '%%PDF-1.4\n%% sample\n' > "$f/Invoice-December.pdf"
touch "$f/island-design/a.qml" "$f/island-design/b.qml" "$f/island-design/c.js"
printf '# Notes\nIsland ideas\n' > "$f/Quickshell-notes.md"
head -c 2048 /dev/zero > "$f/Screen recording.mp4"
python3 -c "import zipfile,sys; z=zipfile.ZipFile(sys.argv[1],'w'); z.write(sys.argv[2],'notes.md'); z.close()" "$f/wallpapers.zip" "$f/Quickshell-notes.md"
cat > "$tmp/shell.qml" <<'QML'
import QtQuick
import Quickshell
import qs.qi.services
import "singletons" as QsS
import "qi/yemi/notchtray" as NTx
import "qi/yemi/notchtray/notchtray.js" as Y
ShellRoot {
    id: root
    FloatingWindow {
        implicitWidth: Y.WIDTH; implicitHeight: Y.HEIGHT
        color: "#17181b"
        Rectangle { id: shot; width: Y.WIDTH; height: Y.HEIGHT; color: "#17181b"
            NTx.NotchTray { id: page; x: 22; y: 16; width: Y.WIDTH - 44; height: Y.HEIGHT - 44 } }
    }
    function find(item, name) {
        if (!item) return null;
        if (item.objectName === name) return item;
        var kids = (item.children || []);
        if (item.contentItem) kids = kids.concat([item.contentItem]);
        for (var i = 0; i < kids.length; i++) { var x = find(kids[i], name); if (x) return x; }
        return null;
    }
    function snap(name) { var d = Quickshell.env("SHOT"); if (d) shot.grabToImage(r => r.saveToFile(d + "/" + name + ".png")); }
    readonly property string dir: Quickshell.env("HOME") + "/files/"
    property var bad: []
    property int step: 0
    property var steps: [
        () => { QsS.Flags.islandTrayLook = "big";
                ShelfState.add(["Beach sunset.jpg", "Invoice-December.pdf", "island-design", "Quickshell-notes.md", "Screen recording.mp4", "wallpapers.zip"]
                               .map(n => "file://" + root.dir + n)) },
        () => {},
        () => {
            if (ShelfState.items.length !== 6) bad.push("items " + ShelfState.items.length + ": " + ShelfState.items.map(i => i.name).join(", "));
            if (!find(page, "trayLook-big")) bad.push("B is not the default look");
            if (!find(page, "trayGrid")) bad.push("no file grid in B");
            snap("tray-big");
            var pdf = ShelfState.items.find(i => i.name === "Invoice-December.pdf");
            if (!pdf) { bad.push("no pdf"); return }
            page.choose(pdf.path, false);
            if (page.current.name !== "Invoice-December.pdf") bad.push("pick " + page.current.name);
            page.act("pin");
        },
        () => {},
        () => {
            var pdf = ShelfState.items.find(i => i.name === "Invoice-December.pdf");
            if (!pdf || !pdf.pinned) bad.push("pin did not reach the backend");
            if (Y.summary(ShelfState.items).indexOf("1 pinned") < 0) bad.push("summary " + Y.summary(ShelfState.items));
            snap("tray-big-picked");
        },
        // the look changes a step after its picture: the picture is taken a moment later, not at once
        () => { QsS.Flags.islandTrayLook = "shelf" },
        () => { if (!find(page, "trayLook-shelf")) bad.push("A did not load"); snap("tray-shelf") },
        () => { QsS.Flags.islandTrayLook = "list" },
        () => { if (!find(page, "trayLook-list")) bad.push("C did not load"); snap("tray-list") },
        () => { QsS.Flags.islandTrayLook = "big"; page.act("remove") },
        () => {},
        () => {
            if (ShelfState.items.length !== 5) bad.push("after remove " + ShelfState.items.length);
            if (ShelfState.items.some(i => i.name === "Invoice-December.pdf")) bad.push("removed file still there");
            console.log("RESULT NOTCHTRAY " + (bad.length ? bad.join("; ") : "ok"));
            Qt.quit();
        }
    ]
    Timer { interval: 900; running: true; repeat: true; onTriggered: { var s = root.step++; if (s < root.steps.length) root.steps[s]() } }
}
QML
log="$(cd "$tmp" && HOME="$tmp/home" XDG_STATE_HOME="$tmp/state" QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=rhi QSG_RHI_BACKEND=opengl QT_OPENGL=es2 timeout 60 quickshell -p "$tmp/shell.qml" 2>&1 | sed -E 's/\x1b\[[0-9;]*m//g')"
errors="$(printf '%s\n' "$log" | grep -E 'notchtray/' | grep -E 'is not a type|ReferenceError|TypeError|is not defined|unavailable|Unable to assign|Cannot assign|Cannot read' || true)"
fail=0
if [ -n "$errors" ]; then printf 'errors:\n%s\n' "$errors"; fail=1; fi
if ! printf '%s\n' "$log" | grep -q 'RESULT NOTCHTRAY ok'; then
    printf '%s\n' "$log" | grep 'RESULT NOTCHTRAY' || printf '%s\n' "$log" | tail -25
    fail=1
fi
d="$qs_root/qi/rosa/overlays/IslandDashboard.qml"
grep -qF 'YEMI-Shell: File tray page' "$d" && grep -qE '\|\| panel\.page===8 \|\| panel\.page===1( \|\| panel\.page===[0-9]+)* \|\| panel\.page===6[ )]' "$d" \
  || { echo "rosa is not patched for the File tray (run qi/tools/qi-yemi.py)"; fail=1; }
[ "$fail" = 0 ] && echo "PASS notchtray" || { echo "FAIL notchtray"; exit 1; }
