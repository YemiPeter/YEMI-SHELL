pragma Singleton
import QtQuick
import Quickshell
// Test fake of singletons/Flags.qml: only the keys the island reads.
Singleton {
    property real uiScale: 1
    property bool dnd: false
    property string barStyle: "island"
    property bool islandGlass: true
    property string islandDockMode: "autohide"
    property bool islandDockMagnify: true
    property var islandDockPinned: []
    property bool islandLyrics: true
    property string islandWeatherPlace: ""
    property string islandKind: "notch"
    property bool glassFrost: true
    property string qiGlassMode: "frosted"
    property real qiGlassOpacity: 0.45
    property int qiGlassFrost: 8
    property bool qiGlassEdge: true
    // the resting island's idle life (qi/yemi/idle)
    property bool idleLife: true
    property string idleFace: "datetime"
    property bool idleClock24: false
    property int idleDateEvery: 5
    property bool idleGlance: false
    property bool idleBreathe: false
    property bool idleSweep: false
    property bool idleSleep: true
    property int idleSleepAfter: 180
}
