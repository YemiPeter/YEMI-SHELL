pragma Singleton
// Test fake of singletons/Theme.qml: the few colours and the font the island cards read.
import QtQuick
import Quickshell

Singleton {
    readonly property color cream: "#f6faf5"
    readonly property color vermLit: "#c8c4a7"
    readonly property color verm: "#a9a58c"
    readonly property color flameCore: "#ffd27a"
    readonly property string font: "Inter"
}
