#!/usr/bin/env bash
# Tests the island launcher's local services (modules/island/launcher/services)
# against fakes of the shell: wallpapers come from the pill's Walls service
# (video files left out) and a pick goes through Walls.apply, i.e. the one
# wallpaper setter; app search, paging and moves come from lib/match.js.
#   bash quickshell/tests/qml/launcher-adapters.sh     exit 0 = all pass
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
import "modules/island/launcher/services"
import "modules/pill/Singletons" as FakePill
ShellRoot {
    property int bad: 0
    function check(name, got, want) {
        var ok = got === want;
        console.log("RESULT " + (ok ? "PASS " : "FAIL ") + name + (ok ? "" : " -> " + JSON.stringify(got) + " (expected " + JSON.stringify(want) + ")"));
        if (!ok) bad++;
    }
    Component.onCompleted: {
        check("no wallpapers: empty list", Wallpapers.list.length, 0);
        FakePill.Walls.entries = [
            { path: "/w/forest.png", name: "forest", mtime: 2, thumb: "/t/forest.png" },
            { path: "/w/clip.mp4", name: "clip", mtime: 1, thumb: "" },
            { path: "/w/sea.jpg", name: "sea", mtime: 0, thumb: "/t/sea.jpg" }];
        check("video wallpapers are in the list", Wallpapers.list.length, 3);
        check("a video is marked as video", Wallpapers.list[1].video, true);
        check("an image is not", Wallpapers.list[0].video, false);
        check("wallpaper path", Wallpapers.list[0].path, "/w/forest.png");
        check("wallpaper thumb", Wallpapers.list[0].thumb, "/t/forest.png");
        FakePill.Walls.current = "/w/sea.jpg";
        LauncherState.open("walls");
        check("opens on the wallpaper in use", LauncherState.wallpaperMatches[LauncherState.wallpaperSelected].path, "/w/sea.jpg");
        LauncherState.close();
        FakePill.Walls.current = "";
        LauncherState.open("walls");
        check("open on walls", LauncherState.shown && LauncherState.pane === "walls", true);
        LauncherState.navigate(1, 0);
        LauncherState.navigate(1, 0);
        LauncherState.activate();
        check("pick goes through Walls.apply", FakePill.Walls.applied, "/w/sea.jpg");
        check("a pick closes the picker", LauncherState.shown, false);
        // carousel style: typing jumps to the best match, the strip keeps every wallpaper
        LauncherState.open("walls");
        LauncherState.query = "sea";
        LauncherState.jumpCarousel();
        check("carousel keeps the whole strip while searching", LauncherState.wallpaperMatches.length, 3);
        check("typing jumps the carousel to the match", LauncherState.wallpaperMatches[LauncherState.wallpaperSelected].path, "/w/sea.jpg");
        LauncherState.close();
        LauncherState.toggle("apps");
        check("toggle opens apps", LauncherState.shown && LauncherState.pane === "apps", true);
        LauncherState.toggle("walls");
        check("other key switches page", LauncherState.shown && LauncherState.pane === "walls", true);
        LauncherState.toggle("walls");
        check("same key closes", LauncherState.shown, false);
        LauncherState.open("apps");
        LauncherState.query = "zzzzzz";
        check("no match: empty list", LauncherState.matches.length, 0);
        var launched = "none";
        LauncherState.launchRequested.connect(function (e) { launched = e ? e.name : "null"; });
        LauncherState.activate();
        check("Enter with no match launches nothing", launched, "none");
        // One click on any wallpaper: it slides to the centre and is applied,
        // and the picker stays open.
        FakePill.Walls.applied = "";
        FakePill.Walls.current = "/w/forest.png";
        LauncherState.open("walls");
        var target = LauncherState.wallpaperMatches[2];
        LauncherState.pickWall(target, 2);
        check("one click applies the clicked wallpaper", FakePill.Walls.applied, target.path);
        check("the clicked wallpaper is now the centre one", LauncherState.wallpaperMatches[LauncherState.wallpaperSelected].path, target.path);
        check("the picker stays open after a click", LauncherState.shown, true);
        // Scrolling past: the video preview waits until the strip settles.
        settle.start();
    }
    Timer {
        id: settle
        interval: 600
        onTriggered: {
            var sel = LauncherState.wallpaperMatches[LauncherState.wallpaperSelected];
            check("the strip settles on the selection after a pause", LauncherState.settledWall === sel, true);
            LauncherState.navigate(1, 0);
            LauncherState.navigate(1, 0);
            check("not settled while still moving", LauncherState.settledWall === null, true);
            settleAgain.start();
        }
    }
    Timer {
        id: settleAgain
        interval: 600
        onTriggered: {
            var sel = LauncherState.wallpaperMatches[LauncherState.wallpaperSelected];
            check("settles again on the new selection", LauncherState.settledWall === sel, true);
            console.log("RESULT DONE bad=" + bad);
            Qt.quit();
        }
    }
}
QML
log="$(cd "$tmp" && timeout 20 quickshell -p "$tmp/shell.qml" 2>&1 | sed -E 's/\x1b\[[0-9;]*m//g')"
errs="$(printf '%s\n' "$log" | grep -E 'is not a type|ReferenceError|TypeError|is not defined|Type .* unavailable|Unable to assign|Failed to load' || true)"
printf '%s\n' "$log" | grep -E "RESULT" | sed 's/^.*RESULT //'
[ -n "$errs" ] && { printf 'QML errors:\n%s\n' "$errs" | head -20; exit 1; }
printf '%s\n' "$log" | grep -q 'RESULT DONE bad=0'
