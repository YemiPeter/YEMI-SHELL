pragma Singleton
import QtQuick
import Quickshell
// Test fake of singletons/Flags.qml: only the keys the island reads.
Singleton {
    property real uiScale: 1
    property bool dnd: false
    property string barStyle: "island"
    property bool islandGlass: true
    property string islandKind: "island"
    property bool islandDashboard: false
    property string islandDockMode: "autohide"
    property bool islandDockMagnify: true
    property var islandDockPinned: []
    property bool islandLyrics: true
    property string islandWeatherPlace: ""
}
