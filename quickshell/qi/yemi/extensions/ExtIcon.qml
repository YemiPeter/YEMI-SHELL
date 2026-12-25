// YEMI-Shell: one Extensions app icon (owner, 2026-12-25, the Droppy row in the island's one design): a big
// rounded square in the extension's colour, lit from the top with a glossy sheen and its own shadow, the
// icon in white, the name underneath. Presses sink it a little; a lit ring marks the open tool.
import QtQuick
import QtQuick.Effects
import "../../island-shelf"
import "../islandstyle.js" as ST
import "extensions.js" as X

Item {
    id: icon
    property string key: ""
    property real u: 1
    property bool open: false
    readonly property var meta: X.item(key) || { title: "", icon: "circle", tint: ["#888", "#444"] }
    signal activated()

    width: X.CELL * u; height: X.CELL_H * u
    objectName: "extIcon-" + key

    Item {
        id: face
        width: X.ICON * icon.u; height: width
        anchors.horizontalCenter: parent.horizontalCenter
        y: 4 * icon.u + (mouse.pressed ? 2 * icon.u : 0)
        scale: mouse.containsMouse && !mouse.pressed ? 1.05 : 1
        Behavior on scale { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
        Behavior on y { NumberAnimation { duration: 90 } }

        RectangularShadow {
            anchors.fill: parent
            radius: X.ICON_R * icon.u
            offset.y: (mouse.pressed ? 2 : 5) * icon.u; blur: 14 * icon.u
            color: ST.C.shadow
        }
        Rectangle {
            anchors.fill: parent
            radius: X.ICON_R * icon.u
            gradient: Gradient {
                GradientStop { position: 0; color: icon.meta.tint[0] }
                GradientStop { position: 1; color: icon.meta.tint[1] }
            }
            border.width: 1; border.color: "#33ffffff"
        }
        // the glossy top half
        Rectangle {
            x: 2 * icon.u; y: 2 * icon.u
            width: parent.width - 4 * icon.u; height: parent.height * 0.48
            radius: (X.ICON_R - 2) * icon.u
            gradient: Gradient {
                GradientStop { position: 0; color: "#59ffffff" }
                GradientStop { position: 1; color: "#00ffffff" }
            }
        }
        ShelfIcon {
            anchors.centerIn: parent
            size: 28 * icon.u
            icon: "notch/" + icon.meta.icon + ".svg"
            color: "white"
        }
        // the open tool: a thin lit ring round the icon
        Rectangle {
            visible: icon.open
            anchors.fill: parent; anchors.margins: -4 * icon.u
            radius: (X.ICON_R + 4) * icon.u
            color: "transparent"; border.width: 2; border.color: "#d0ffffff"
        }
    }
    Text {
        anchors.horizontalCenter: parent.horizontalCenter
        y: face.y + face.height + 7 * icon.u
        width: parent.width - 4 * icon.u
        horizontalAlignment: Text.AlignHCenter
        text: icon.meta.title
        color: icon.open ? "white" : ST.C.text
        elide: Text.ElideRight
        font.pixelSize: ST.T.sm * icon.u; font.weight: icon.open ? Font.DemiBold : Font.Medium
    }
    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: icon.activated()
    }
    Accessible.role: Accessible.Button
    Accessible.name: meta.title
    Accessible.onPressAction: activated()
}
