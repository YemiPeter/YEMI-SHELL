pragma Singleton
import QtQuick
import Quickshell
// Test fake of the shell service of the same name (only what the island adapters read).
Singleton {
    property real volume: 0
    property bool muted: false
    property var source: null
    property bool sourceMuted: false
    property real lastSet: -1
    function setVolume(v) { lastSet = v; volume = v; }
    function toggleSourceMute() { sourceMuted = !sourceMuted; }
    function toggleMute() { muted = !muted; }
}
