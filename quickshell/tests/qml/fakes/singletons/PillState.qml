pragma Singleton
import QtQuick
import Quickshell
// Test fake of singletons/PillState.qml: records surface requests.
Singleton {
    property string lastMon: ""
    property string lastSurface: ""
    function toggleSurface(mon, surface) { lastMon = mon; lastSurface = surface; }
}
