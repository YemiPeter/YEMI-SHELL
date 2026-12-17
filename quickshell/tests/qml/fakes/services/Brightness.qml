pragma Singleton
import QtQuick
import Quickshell
// Test fake of the shell service of the same name (only what the island adapters read).
Singleton {
    property real brightness: 0
    property real maxBrightness: 1
    readonly property real level: brightness
    property real lastSet: -1
    function setBrightness(v) { lastSet = v; brightness = v; }
}
