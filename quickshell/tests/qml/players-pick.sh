#!/usr/bin/env bash
# Tests the active-player rule in services/Players.qml with fake MPRIS players
# (a real Quickshell instance, but no real players or windows are needed).
#   bash quickshell/tests/qml/players-pick.sh        exit 0 = all pass
set -u
here="$(cd "$(dirname "$0")" && pwd)"
src="$here/../../services/Players.qml"
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
. "$(dirname "$0")/throwaway-home.inc"
mkdir -p "$tmp/S"
cp "$src" "$tmp/S/Players.qml"
echo "singleton Players Players.qml" > "$tmp/S/qmldir"
cat > "$tmp/shell.qml" <<'QML'
import QtQuick
import Quickshell
import "S"
ShellRoot {
    function mk(id, o) { return Object.assign({ identity: id, isPlaying: false, canControl: true, trackTitle: "" }, o || {}); }
    function name(p) { return p ? p.identity : "null"; }
    Component.onCompleted: {
        var browser = mk("Firefox"), music = mk("Spotify", { trackTitle: "Song" }), skwd = mk("skwd-music", { isPlaying: true, trackTitle: "x" });
        var cases = [
            ["empty list", name(Players.pick([])), "null"],
            ["null list", name(Players.pick(null)), "null"],
            ["playing wins", name(Players.pick([browser, mk("VLC", { isPlaying: true }), music])), "VLC"],
            ["paused-with-track beats an empty browser endpoint", name(Players.pick([browser, music])), "Spotify"],
            ["skwd-music never chosen, even playing", name(Players.pick([skwd, browser])), "Firefox"],
            ["only skwd-music -> none", name(Players.pick([skwd])), "null"],
            ["controllable beats uncontrollable", name(Players.pick([mk("A", { canControl: false }), mk("B")])), "B"],
            ["nothing controllable -> first", name(Players.pick([mk("A", { canControl: false }), mk("B", { canControl: false })])), "A"],
            ["playerctld proxy never chosen", name(Players.pick([mk("playerctld", { isPlaying: true }), music])), "Spotify"],
            ["null entries tolerated", name(Players.pick([null, undefined, music])), "Spotify"]
        ];
        var bad = 0;
        for (var i = 0; i < cases.length; i++) {
            var ok = cases[i][1] === cases[i][2]; if (!ok) bad++;
            console.log("RESULT " + (ok ? "PASS " : "FAIL ") + cases[i][0] + (ok ? "" : " -> " + cases[i][1] + " (expected " + cases[i][2] + ")"));
        }
        console.log("RESULT DONE bad=" + bad);
        Qt.quit();
    }
}
QML
out="$(cd /tmp && timeout 20 quickshell -p "$tmp/shell.qml" 2>&1 | sed -E 's/\x1b\[[0-9;]*m//g' | grep -E "RESULT" | sed 's/^.*RESULT //')"
printf '%s\n' "$out"
printf '%s\n' "$out" | grep -q '^DONE bad=0$'
