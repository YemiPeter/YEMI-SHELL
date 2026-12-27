pragma Singleton
// Test stand-in for singletons/IslandTint.qml: the island's solid greys (islandstyle.js), no wallpaper.
import QtQuick
import Quickshell

Singleton {
    readonly property string material: "solid"
    readonly property bool dynamic: false
    readonly property color island: "#17181b"
    property bool openBlack: false
    readonly property color ground: openBlack ? "#000000" : "#17181b"
    readonly property color islandTop: "#1b1c20"
    readonly property color pop: "#1c1d21"
    readonly property color cardTop: "#393a41"
    readonly property color cardBottom: "#24252a"
    readonly property color pill: "#2b2c32"
    readonly property color pillHover: "#3d3e45"
    readonly property color well: "#1f2024"
    readonly property color track: "#2a2b30"
}
