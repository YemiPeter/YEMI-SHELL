#!/usr/bin/env bash
# The island's Sound sources page (qi/yemi/notchsound/NotchSound.qml; owner, 2026-12-25): it loads against the
# real shell and this machine's real Pipewire, shows B (devices + apps) by default with the current output's
# name, one row per playing app (rosa's grouping), switches to apps using a mic and back, the boost, and A (desk)
# and C (list) through Flags.islandSoundLook (in a throwaway state folder). It only reads: no volume, mute or
# device is changed. Checks that rosa's page 10 is this page (patch rosasound). SHOT=<dir> saves each look.
#   bash quickshell/tests/qml/notchsound.sh        exit 0 = pass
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
import Quickshell.Services.Pipewire
import qs.qi.services
import "singletons" as QsS
import "qi/yemi/notchsound" as NSx
import "qi/yemi/notchsound/notchsound.js" as S
ShellRoot {
    id: root
    FloatingWindow {
        implicitWidth: S.WIDTH; implicitHeight: S.HEIGHT
        color: "#17181b"
        Rectangle { id: shot; width: S.WIDTH; height: S.HEIGHT; color: "#17181b"
            NSx.NotchSound { id: page; x: 22; y: 16; width: S.WIDTH - 44; height: S.HEIGHT - 44 } }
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
    property var bad: []
    property int step: 0
    // one thing per tick, so a picture is never taken half-way through a change
    property var steps: [
        () => { QsS.Flags.islandSoundLook = "devices" },
        () => {},   // Pipewire fills in the volumes
        () => {
            if (!find(page, "soundLook-devices")) bad.push("B is not the default look");
            var want = AudioApps.groups(S.appStreams(Pipewire.nodes.values, false), true).length;
            if (page.apps.length !== want) bad.push("apps " + page.apps.length + " want " + want);
            var list = find(page, "soundAppList");
            if (!list || list.count !== want) bad.push("rows " + (list ? list.count : "none"));
            if (Pipewire.defaultAudioSink && page.device !== Pipewire.defaultAudioSink) bad.push("not the current output");
        },
        () => snap("sound-devices"),
        () => { page.mics = true },
        () => { if (page.device !== Pipewire.defaultAudioSource) bad.push("mics mode shows no microphone") },
        () => snap("sound-devices-mics"),
        () => { page.mics = false; page.boost = true },
        () => { if (!page.boost) bad.push("boost") },
        () => { page.boost = false; QsS.Flags.islandSoundLook = "desk" },
        () => { if (!find(page, "soundLook-desk")) bad.push("A did not load") },
        () => snap("sound-desk"),
        () => { QsS.Flags.islandSoundLook = "list" },
        () => { if (!find(page, "soundLook-list")) bad.push("C did not load"); if (!find(page, "soundTile-output")) bad.push("no output tile") },
        () => snap("sound-list"),
        () => { console.log("RESULT NOTCHSOUND " + (bad.length ? bad.join("; ") : "ok")); Qt.quit() }
    ]
    Timer { interval: 700; running: true; repeat: true; onTriggered: { var s = root.step++; if (s < root.steps.length) root.steps[s]() } }
}
QML
log="$(cd "$tmp" && XDG_STATE_HOME="$tmp/state" QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=rhi QSG_RHI_BACKEND=opengl QT_OPENGL=es2 timeout 60 quickshell -p "$tmp/shell.qml" 2>&1 | sed -E 's/\x1b\[[0-9;]*m//g')"
errors="$(printf '%s\n' "$log" | grep -E 'notchsound/' | grep -E 'is not a type|ReferenceError|TypeError|is not defined|unavailable|Unable to assign|Cannot assign|Cannot read' || true)"
fail=0
if [ -n "$errors" ]; then printf 'errors:\n%s\n' "$errors" | head -10; fail=1; fi
if ! printf '%s\n' "$log" | grep -q 'RESULT NOTCHSOUND ok'; then
    printf '%s\n' "$log" | grep 'RESULT NOTCHSOUND' || printf '%s\n' "$log" | tail -25
    fail=1
fi
d="$qs_root/qi/rosa/overlays/IslandDashboard.qml"
grep -qF 'YEMI-Shell: Sound sources page' "$d" && grep -qE '\|\| panel\.page===8 \|\| panel\.page===1( \|\| panel\.page===[0-9]+)* \|\| panel\.page===10[ )]' "$d" \
  || { echo "rosa is not patched for Sound sources (run qi/tools/qi-yemi.py)"; fail=1; }
[ "$fail" = 0 ] && echo "PASS notchsound" || { echo "FAIL notchsound"; exit 1; }
