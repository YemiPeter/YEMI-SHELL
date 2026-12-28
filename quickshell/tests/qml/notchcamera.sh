#!/usr/bin/env bash
# The island's Camera mirror, layout A (qi/yemi/notchcamera/NotchCamera.qml; owner, 2026-12-25): it loads
# against the real shell with the real camera kept off (allowCamera false: the webcam and its light never come
# on), starts closed ("Open camera"), opens with the "Camera on" dot and the four keys, Mirror and Light
# toggle, Stop closes it, and hiding the page closes it too. Checks that rosa's page 5 is this page (patch
# rosacamera). SHOT=<dir> saves the closed and open card there.
#   bash quickshell/tests/qml/notchcamera.sh        exit 0 = pass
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
import "qi/yemi/notchcamera" as NCx
import "qi/yemi/notchcamera/notchcamera.js" as K
ShellRoot {
    id: root
    FloatingWindow {
        implicitWidth: K.WIDTH; implicitHeight: K.HEIGHT
        color: "#17181b"
        Rectangle { id: shot; width: K.WIDTH; height: K.HEIGHT; color: "#17181b"
            NCx.NotchCamera { id: page; allowCamera: false; x: 22; y: 16; width: K.WIDTH - 44; height: K.HEIGHT - 44 } }
    }
    function find(item, name) {
        if (!item) return null;
        if (item.objectName === name) return item;
        var kids = item.children || [];
        for (var i = 0; i < kids.length; i++) { var x = find(kids[i], name); if (x) return x; }
        return null;
    }
    function snap(name) { var d = Quickshell.env("SHOT"); if (d) shot.grabToImage(r => r.saveToFile(d + "/" + name + ".png")); }
    property var bad: []
    property int step: 0
    property var steps: [
        () => {
            if (page.requested) bad.push("camera on at start");
            if (!find(page, "cameraClosed").visible) bad.push("no Open camera");
            if (find(page, "cameraOpenView").visible) bad.push("picture shows while closed");
        },
        () => snap("camera-closed"),
        () => find(page, "cameraOpen").pressed(),
        () => {
            if (!page.requested) bad.push("Open camera did nothing");
            if (!find(page, "cameraOpenView").visible || !find(page, "cameraLiveDot").visible) bad.push("no picture or no Camera on dot");
            for (var k of ["cameraMirror", "cameraLight", "cameraSnapshot", "cameraStop"]) if (!find(page, k)) bad.push("no " + k);
            find(page, "cameraLight").pressed(); find(page, "cameraMirror").pressed();
        },
        () => { if (!page.light || page.mirrored) bad.push("Light / Mirror did not toggle") },
        () => snap("camera-open"),
        () => find(page, "cameraStop").pressed(),
        () => { if (page.requested) bad.push("Stop did not close") ; find(page, "cameraOpen").pressed() },
        () => { page.visible = false },
        () => { if (page.requested) bad.push("hiding the page left the camera on");
                console.log("RESULT NOTCHCAMERA " + (bad.length ? bad.join("; ") : "ok")); Qt.quit() }
    ]
    Timer { interval: 600; running: true; repeat: true; onTriggered: { var s = root.step++; if (s < root.steps.length) root.steps[s]() } }
}
QML
log="$(cd "$tmp" && XDG_STATE_HOME="$tmp/state" QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=rhi QSG_RHI_BACKEND=opengl QT_OPENGL=es2 timeout 40 quickshell -p "$tmp/shell.qml" 2>&1 | sed -E 's/\x1b\[[0-9;]*m//g')"
errors="$(printf '%s\n' "$log" | grep -E 'notchcamera/' | grep -E 'is not a type|ReferenceError|TypeError|is not defined|unavailable|Unable to assign|Cannot assign|Cannot read' || true)"
fail=0
if [ -n "$errors" ]; then printf 'errors:\n%s\n' "$errors" | head; fail=1; fi
if ! printf '%s\n' "$log" | grep -q 'RESULT NOTCHCAMERA ok'; then
    printf '%s\n' "$log" | grep 'RESULT NOTCHCAMERA' || printf '%s\n' "$log" | tail -25
    fail=1
fi
d="$qs_root/qi/rosa/overlays/IslandDashboard.qml"
grep -qF 'YEMI-Shell: Camera mirror page' "$d" && grep -qE '\|\| panel\.page===8 \|\| panel\.page===1( \|\| panel\.page===[0-9]+)* \|\| panel\.page===5[ )]' "$d" \
  || { echo "rosa is not patched for the Camera mirror (run qi/tools/qi-yemi.py)"; fail=1; }
[ "$fail" = 0 ] && echo "PASS notchcamera" || { echo "FAIL notchcamera"; exit 1; }
