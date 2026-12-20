pragma Singleton
import QtQuick
import Quickshell
// Test fake of the shell service of the same name. Models the real service's
// behaviour, not the adapter's assumptions.
Singleton {
    // Real: maxBrightness is a constant 1.0; a backlight exists only when
    // backlightDevice is set.
    property real brightness: 0.5
    property bool backlightAvailable: true
    function readBrightness() {}
    readonly property real maxBrightness: 1.0
    readonly property real level: brightness
    property string backlightDevice: ""
    property real lastSet: -1
    function setBrightness(v) { lastSet = v; brightness = v; }
}
