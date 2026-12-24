// YEMI-Shell: the brightness icon as a living sun (owner, 2026-12-24): the brighter the screen, the more
// it shines. Its rays grow longer and stronger and a warm glow swells behind it; turning the brightness
// down shrinks the rays and dims the core, until at the bottom only a faint disc is left.
// `level` 0..1. Drawn in QML, so it needs no icon file.
import QtQuick
import "notchosd.js" as O

Item {
    id: sun
    property real level: 0.5
    property color tint: "white"
    property color glow: "#ffd27a"
    implicitWidth: 18; implicitHeight: 18

    readonly property var look: O.sunLook(level)
    readonly property real s: Math.min(width, height)

    // the warm glow behind it
    Rectangle {
        anchors.centerIn: parent
        width: sun.s * sun.look.glowSize; height: width; radius: width / 2
        color: sun.glow
        opacity: sun.look.glow
        Behavior on width { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
        Behavior on opacity { NumberAnimation { duration: 200 } }
    }
    // eight rays
    Repeater {
        model: 8
        Item {
            required property int index
            anchors.centerIn: parent
            width: sun.s; height: sun.s
            rotation: index * 45
            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                y: sun.s / 2 - sun.s * sun.look.rayFrom - height
                width: Math.max(1.4, sun.s * 0.11); height: sun.s * sun.look.rayLen
                radius: width / 2
                color: sun.tint
                opacity: sun.look.rays
                Behavior on height { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
                Behavior on y { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
                Behavior on opacity { NumberAnimation { duration: 200 } }
            }
        }
    }
    // the core
    Rectangle {
        anchors.centerIn: parent
        width: sun.s * sun.look.core; height: width; radius: width / 2
        color: sun.tint
        opacity: sun.look.coreAlpha
        Behavior on width { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
        Behavior on opacity { NumberAnimation { duration: 200 } }
    }
}
