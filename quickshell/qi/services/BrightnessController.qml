pragma Singleton
// YEMI-Shell bridge for Quickintosh's BrightnessController (rosa's brightness, the shelf):
// reads and sets the shell's own services/Brightness instead of polling their
// tools/brightness.py every 30 s. Same interface: available, value (0-1), set(), change().
import QtQuick
import Quickshell
import "../../services" as QsServices

Singleton {
    id: root
    readonly property bool available: QsServices.Brightness.backlightAvailable
    readonly property bool ready: available
    readonly property real value: QsServices.Brightness.brightness
    readonly property string error: ""
    function set(fraction) { QsServices.Brightness.setBrightness(Math.max(0.01, Math.min(1, fraction))) }
    function change(delta) { set(value + delta) }
    function refresh() { QsServices.Brightness.readBrightness() }
}
