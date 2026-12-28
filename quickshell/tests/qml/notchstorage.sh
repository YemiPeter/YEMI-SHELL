#!/usr/bin/env bash
# The island's Storage page (qi/yemi/notchstorage/NotchStorage.qml; owner, 2026-12-25): it loads against the
# real shell and rosa's real backend in a throwaway home with sample folders, shows the disk (rosa's numbers),
# measures the folders with du (biggest first), and opens the Clean up and Apps panels. It never presses Move to
# Trash or Uninstall. Checks that rosa's page 14 is this page (patch rosastorage). SHOT=<dir> saves pictures.
#   bash quickshell/tests/qml/notchstorage.sh        exit 0 = pass
set -u
here="$(cd "$(dirname "$0")" && pwd)"
qs_root="$(cd "$here/../.." && pwd)"
tmp="$(mktemp -d)"
. "$(dirname "$0")/throwaway-home.inc"
trap 'rm -rf "${tmp:?}"' EXIT
cp -a "$qs_root/." "$tmp/"
h="$tmp/home"
mkdir -p "$tmp/state" "$h/Downloads" "$h/Pictures" "$h/Videos" "$h/.cache/thing"
head -c 3000000 /dev/zero > "$h/Videos/clip.mp4"
head -c 1000000 /dev/zero > "$h/Pictures/a.png"
head -c 200000 /dev/zero > "$h/Downloads/b.zip"
head -c 50000 /dev/zero > "$h/.cache/thing/c.bin"
cat > "$tmp/shell.qml" <<'QML'
import QtQuick
import Quickshell
import qs.qi.services
import "qi/yemi/notchstorage" as NSx
import "qi/yemi/notchstorage/notchstorage.js" as D
ShellRoot {
    id: root
    FloatingWindow {
        id: win
        implicitWidth: D.WIDTH; implicitHeight: D.HEIGHT
        color: "#17181b"
        Rectangle { id: shot; width: D.WIDTH; height: D.HEIGHT; color: "#17181b"
            NSx.NotchStorage { id: page; x: 22; y: 16; width: D.WIDTH - 44; height: D.HEIGHT - 44 } }
    }
    function find(item, name) {
        if (!item) return null;
        if (item.objectName === name) return item;
        var kids = (item.children || []);
        for (var i = 0; i < kids.length; i++) { var x = find(kids[i], name); if (x) return x; }
        return null;
    }
    function snap(name) { var d = Quickshell.env("SHOT"); if (d) shot.grabToImage(r => r.saveToFile(d + "/" + name + ".png")); }
    property var bad: []
    property int step: 0
    function snapAll(name) { var d = Quickshell.env("SHOT"); if (d) win.contentItem.grabToImage(r => r.saveToFile(d + "/" + name + ".png")); }
    property var steps: [
        () => {},
        () => {},
        () => {
            if (!(ShelfState.storageInfo.total > 0)) bad.push("no disk numbers");
            if (find(page, "storageUsed").text.indexOf(" used") < 0) bad.push("used " + find(page, "storageUsed").text);
            var names = page.folders.map(f => f.name);
            if (JSON.stringify(names.slice(0, 3)) !== JSON.stringify(["Videos", "Pictures", "Downloads"])) bad.push("folders " + names);
            if (names.indexOf("Cache") < 0) bad.push("no cache folder");
        },
        () => snap("storage"),
        () => find(page, "storageCleanup").pressed(),
        () => {},
        () => { if (!page.cleanupOpen) bad.push("Clean up panel did not open") },
        () => snapAll("storage-cleanup"),
        () => { page.closePanels(); find(page, "storageApps").pressed() },
        () => {},
        () => { if (!page.appsOpen) bad.push("Apps panel did not open") },
        () => snapAll("storage-apps"),
        () => { console.log("RESULT NOTCHSTORAGE " + (bad.length ? bad.join("; ") : "ok")); Qt.quit() }
    ]
    Timer { interval: 900; running: true; repeat: true; onTriggered: { var s = root.step++; if (s < root.steps.length) root.steps[s]() } }
}
QML
log="$(cd "$tmp" && HOME="$h" XDG_STATE_HOME="$tmp/state" QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=rhi QSG_RHI_BACKEND=opengl QT_OPENGL=es2 timeout 60 quickshell -p "$tmp/shell.qml" 2>&1 | sed -E 's/\x1b\[[0-9;]*m//g')"
errors="$(printf '%s\n' "$log" | grep -E 'notchstorage/' | grep -E 'is not a type|ReferenceError|TypeError|is not defined|unavailable|Unable to assign|Cannot assign|Cannot read' || true)"
fail=0
if [ -n "$errors" ]; then printf 'errors:\n%s\n' "$errors" | head; fail=1; fi
if ! printf '%s\n' "$log" | grep -q 'RESULT NOTCHSTORAGE ok'; then
    printf '%s\n' "$log" | grep 'RESULT NOTCHSTORAGE' || printf '%s\n' "$log" | tail -25
    fail=1
fi
d="$qs_root/qi/rosa/overlays/IslandDashboard.qml"
grep -qF 'YEMI-Shell: Storage page' "$d" && grep -qE '\|\| panel\.page===8 \|\| panel\.page===1( \|\| panel\.page===[0-9]+)* \|\| panel\.page===14[ )]' "$d" \
  || { echo "rosa is not patched for the Storage page (run qi/tools/qi-yemi.py)"; fail=1; }
[ "$fail" = 0 ] && echo "PASS notchstorage" || { echo "FAIL notchstorage"; exit 1; }
