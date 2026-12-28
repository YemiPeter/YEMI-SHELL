// YEMI-Shell: the line through an icon that is switched off (docs/BAR.md): it springs across.
import QtQuick

Item {
    id: k
    property real size: 18
    property color ink: "white"
    property bool on: false
    property bool moving: true
    width: size; height: size
    visible: grow.value > 0.01
    readonly property Spring grow: Spring { on: k.on; moving: k.moving }
    Item {
        anchors.centerIn: parent; rotation: 45
        width: k.size * 1.1 * k.grow.value; height: k.size * 0.1
        Rectangle { width: parent.width; height: parent.height; radius: height / 2; color: k.ink }
    }
}
