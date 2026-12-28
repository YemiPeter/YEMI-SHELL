#!/usr/bin/env bash
# Loads the island launcher: its window type (not shown, so nothing appears on
# screen) and both pages filled with data (real installed apps, fake
# wallpapers), and fails on any QML load or binding error.
#   bash quickshell/tests/qml/launcher-load.sh        exit 0 = pass
set -u
here="$(cd "$(dirname "$0")" && pwd)"
qs_root="$here/../.."
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
. "$(dirname "$0")/throwaway-home.inc"
mkdir -p "$tmp/modules"
cp -r "$qs_root/modules/island" "$tmp/modules/island"
cp -r "$here/fakes/." "$tmp/"
cat > "$tmp/shell.qml" <<'QML'
import QtQuick
import Quickshell
import "modules/island/launcher"
import "modules/island/launcher/services"
import "modules/pill/Singletons" as FakePill
ShellRoot {
    LauncherRoot {}
    property var pages: Item {
        width: 1920; height: 1000
        AppsPage { id: ap }
        WallpaperVideoPool { id: pool }
        WallpapersPage { id: wp }
    }
    Component.onCompleted: {
        FakePill.Walls.entries = [{ path: "/w/a.png", thumb: "/w/a.png" }, { path: "/w/b.png", thumb: "/w/b.png" }];
        LauncherState.pane = "apps";
        ap.resetEntrance();
        LauncherState.pane = "walls";
        wp.resetEntrance();
    }
    Timer {
        interval: 2500; running: true
        onTriggered: {
            // Open the apps page twice in a row (on no real monitor, so no
            // window shows). Each open must replay the grid's entrance:
            // faint right after opening, fully visible a moment later.
            LauncherState.open("apps", "test-no-such-monitor");
            reopen.start();
        }
    }
    Timer {
        id: reopen
        interval: 1500
        onTriggered: {
            LauncherState.close();
            LauncherState.open("apps", "test-no-such-monitor");
            early.start();
        }
    }
    property real earlyOpacity: -1
    Timer {
        id: early
        interval: 30
        onTriggered: { earlyOpacity = ap.children[0].opacity; seen.start(); }
    }
    Timer {
        id: seen
        interval: 1500
        onTriggered: {
            // Video previews: a player opens for a video when it is looked at,
            // and every player is freed when the picker closes (memory).
            pool.open("/w/clip.mp4");
            var opened = pool.openCount;
            LauncherState.close();
            console.log("RESULT POOL " + (opened === 1 && pool.openCount === 0 ? "ok" : "bad opened=" + opened + " after-close=" + pool.openCount));
            var shown = ap.children[0].opacity;
            var ok = earlyOpacity < 0.6 && shown > 0.9;
            console.log("RESULT APPS " + (ok ? "visible" : "invisible") + " early=" + earlyOpacity.toFixed(3) + " later=" + shown.toFixed(3));
            console.log("RESULT LOADED apps=" + Apps.all.length + " walls=" + Wallpapers.list.length);
            Qt.quit();
        }
    }
}
QML
log="$(cd "$tmp" && timeout 20 quickshell -p "$tmp/shell.qml" 2>&1 | sed -E 's/\x1b\[[0-9;]*m//g')"
bad="$(printf '%s\n' "$log" | grep -E 'is not a type|ReferenceError|TypeError|Cannot |is not defined|Type .* unavailable|failed to load|Unable to assign' | grep -v 'Cannot open' || true)"
if ! printf '%s\n' "$log" | grep -q 'RESULT LOADED'; then
    printf '%s\n' "$log" | tail -15; echo "DONE bad=1 (did not finish loading)"; exit 1
fi
printf '%s\n' "$log" | grep 'RESULT LOADED' | sed 's/^.*RESULT //'
if ! printf '%s\n' "$log" | grep -q 'RESULT APPS visible'; then
    printf '%s\n' "$log" | grep 'RESULT APPS'; echo "the app grid must fade in again on every open"; echo "DONE bad=1"; exit 1
fi
if ! printf '%s\n' "$log" | grep -q 'RESULT POOL ok'; then
    printf '%s\n' "$log" | grep 'RESULT POOL'; echo "video players must open on demand and be freed when the picker closes"; echo "DONE bad=1"; exit 1
fi
if [ -n "$bad" ]; then printf '%s\n' "$bad" | head -20; echo "DONE bad=1"; exit 1; fi
echo "DONE bad=0"
